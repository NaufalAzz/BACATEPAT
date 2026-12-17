<?php

namespace App\Services;

use App\Jobs\GenerateLearningAudio;
use Carbon\CarbonImmutable;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Log;
use Illuminate\Support\Facades\Storage;

class LearningNarration
{
    public static function hash(string $text): string
    {
        if (config('learning_audio.supertonic_python')) return self::supertonicHash($text);
        return self::geminiHash($text);
    }

    public static function supertonicHash(string $text): string
    {
        return hash('sha256', "supertonic-3:id:F1:0.85:steps10:pause0.4\0".$text);
    }

    private static function geminiHash(string $text): string
    {
        return hash('sha256', GeminiNarrator::MODEL."\0".GeminiNarrator::VOICE."\0".GeminiNarrator::STYLE."\0".$text);
    }

    public static function segments(string $text): array
    {
        $parts = []; $part = '';
        foreach (preg_split('/(?<=[.!?\s])/u', $text, -1, PREG_SPLIT_NO_EMPTY) as $word) {
            if (strlen($part.$word) > 6000 && $part !== '') { $parts[] = $part; $part = ''; }
            while (strlen($word) > 6000) {
                $prefix = mb_strcut($word, 0, 6000, 'UTF-8'); $parts[] = $prefix; $word = substr($word, strlen($prefix));
            }
            $part .= $word;
        }
        if ($part !== '') $parts[] = $part;
        return $parts;
    }

    public function ensure(string $text): ?object
    {
        if (trim($text) === '') return null;
        $hash = self::hash($text);
        DB::table('learning_audio')->insertOrIgnore(['hash' => $hash, 'text' => $text, 'created_at' => now(), 'updated_at' => now()]);
        $this->enqueue($hash);
        return DB::table('learning_audio')->where('hash', $hash)->first();
    }

    public function sync(string $kind, int $id): void
    {
        try {
            $row = DB::table($kind === 'material' ? 'materials' : 'questions')->find($id);
            if (!$row) return;
            if (DB::table('users')->where('id', $row->teacher_id)->where('username', 'like', 'public-demo-%')->exists()) return;
            foreach ($kind === 'material' ? [$row->content] : [$row->prompt, $row->stimulus_text ?? ''] as $text) $this->ensure($text);
        } catch (\Throwable) {
            Log::warning('Learning audio scheduling unavailable', ['kind' => $kind, 'id' => $id]);
        }
    }

    public function enqueue(string $hash): void
    {
        if (!config('learning_audio.enabled')) return;
        DB::transaction(function () use ($hash) {
            $q = DB::table('learning_audio')->where('hash', $hash);
            $row = $q->lockForUpdate()->first();
            if (!$row || !in_array($row->status, ['pending', 'processing'])) return;
            if ($hash !== self::hash($row->text)) return;
            if (DB::table('jobs')->where('queue', 'learning-audio')->where('payload', 'like', '%'.$hash.'%')->exists()) return;
            if ($row->queued_at && CarbonImmutable::parse($row->queued_at)->isAfter(now()->subMinutes(10))) return;
            if ($row->lease_until && CarbonImmutable::parse($row->lease_until)->isFuture()) return;
            $q->update(['queued_at' => now()]);
            DB::afterCommit(function () use ($hash, $row) {
                try {
                    \Illuminate\Support\Facades\Bus::dispatch((new GenerateLearningAudio($hash))
                        ->onConnection('learning_audio')->onQueue('learning-audio')
                        ->delay($row->available_at ? CarbonImmutable::parse($row->available_at) : now())->beforeCommit());
                } catch (\Throwable) {
                    Log::warning('Learning audio queue unavailable', ['hash' => $hash]);
                    try { DB::table('learning_audio')->where('hash', $hash)->update(['queued_at' => null]); } catch (\Throwable) {}
                }
            });
        });
    }

    public static function nextDay(): CarbonImmutable
    {
        return CarbonImmutable::now('America/Los_Angeles')->addDay()->startOfDay()->utc();
    }

    public function reserve(string $text): ?CarbonImmutable
    {
        return DB::transaction(function () use ($text) {
            $q = DB::table('learning_audio_quota')->where('id', 1);
            $row = $q->lockForUpdate()->firstOrFail();
            $now = CarbonImmutable::now(); $day = $now->setTimezone('America/Los_Angeles')->toDateString();
            $count = $row->day === $day ? $row->requests : 0;
            if ($row->blocked_until && CarbonImmutable::parse($row->blocked_until)->isFuture()) return CarbonImmutable::parse($row->blocked_until);
            if ($count >= 10) return self::nextDay();
            $recent = array_values(array_filter(json_decode($row->recent, true), fn ($r) => $r['at'] > $now->timestamp - 60));
            // UTF-8 byte count conservatively bounds input tokens, including style and framing.
            $tokens = strlen($text) + strlen(GeminiNarrator::STYLE) + 1024;
            if (count($recent) >= 3 || array_sum(array_column($recent, 'tokens')) + $tokens > 10000) return $now->addSeconds(61);
            $recent[] = ['at' => $now->timestamp, 'tokens' => $tokens];
            $q->update(['day' => $day, 'requests' => $count + 1, 'recent' => json_encode($recent)]);
            return null;
        });
    }

    public function status(string $text): array
    {
        if (trim($text) === '') return ['status' => 'unavailable'];
        $row = DB::table('learning_audio')->where('hash', self::hash($text))->first();
        if (!$row || $row->status !== 'ready') {
            foreach ([self::supertonicHash($text), self::geminiHash($text)] as $candidateHash) {
                $candidate = DB::table('learning_audio')->where('hash', $candidateHash)->where('status', 'ready')->first();
                if ($candidate && Storage::disk('local')->exists('learning-audio/'.$candidate->hash.'/audio.mp3')) {
                    $row = $candidate;
                    break;
                }
            }
        }
        if (!$row) return ['status' => 'unavailable'];
        $status = $row->status;
        if ($status === 'ready' && !Storage::disk('local')->exists('learning-audio/'.$row->hash.'/audio.mp3')) $status = 'error';
        return ['status' => $status === 'processing' ? 'pending' : $status, 'version' => $row->hash,
            'provider' => hash_equals(self::supertonicHash($text), $row->hash) ? 'supertonic-3' : null,
            'available_at' => $row->available_at, 'error_code' => $status === 'error' ? ($row->error_code ?? 'file_missing') : null];
    }
}
