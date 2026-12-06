<?php

namespace App\Jobs;

use App\Services\GeminiNarrator;
use App\Services\LearningNarration;
use Illuminate\Contracts\Queue\ShouldQueue;
use Illuminate\Foundation\Queue\Queueable;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Storage;
use Illuminate\Support\Str;
use Symfony\Component\Process\Process;

class GenerateLearningAudio implements ShouldQueue
{
    use Queueable;
    public int $tries = 0;
    public int $timeout = 210;
    public function __construct(public readonly string $hash) {}

    public function handle(LearningNarration $service, GeminiNarrator $provider): void
    {
        if (!config('learning_audio.enabled')) { $this->release(3600); return; }
        $lease = (string) Str::uuid();
        $row = DB::transaction(function () use ($lease) {
            $q = DB::table('learning_audio')->where('hash', $this->hash);
            $row = $q->lockForUpdate()->first();
            if (!$row || in_array($row->status, ['ready', 'error'])) return null;
            if ($this->hash !== LearningNarration::hash($row->text)) return null;
            if ($row->lease_until && now()->lt($row->lease_until)) return null;
            $q->update(['lease' => $lease, 'lease_until' => now()->addSeconds(240), 'status' => 'processing', 'queued_at' => now()]);
            return $row;
        });
        if (!$row) return;
        $owned = fn () => DB::table('learning_audio')->where('hash', $this->hash)->where('lease', $lease);
        $disk = Storage::disk('local'); $directory = 'learning-audio/'.$this->hash;
        $delay = null;
        try {
            $local = $this->hash === LearningNarration::supertonicHash($row->text);
            if (!config($local ? 'learning_audio.supertonic_python' : 'learning_audio.key')) throw new \RuntimeException('not_configured');
            $disk->makeDirectory($directory);
            $segments = LearningNarration::segments($row->text);
            $sources = [];
            foreach ($segments as $i => $text) {
                $path = $directory.'/part-'.$i.'.wav';
                if (!$disk->exists($path)) {
                    if ($local) {
                        $wav = $disk->path($directory.'/'.$lease.'.wav');
                        try {
                            $process = new Process([config('learning_audio.supertonic_python'), base_path('bin/supertonic-narration.py'), $wav]);
                            $process->setInput($text)->setTimeout(120)->mustRun();
                            $bytes = file_get_contents($wav);
                            if (!$bytes) throw new \RuntimeException('invalid_audio');
                        } finally {
                            if (is_file($wav)) unlink($wav);
                        }
                    } else {
                        $delay = $service->reserve($text);
                        if ($delay) break;
                        $bytes = $provider->generate($text);
                    }
                    if (!$disk->put($path, $bytes)) throw new \RuntimeException('storage_failed');
                    // Yield after one request so queued materials share the free quota.
                    if ($i < count($segments) - 1) { $delay = now()->addSeconds($local ? 1 : 22); break; }
                }
                $sources[] = $disk->path($path);
            }
            if (!$delay) {
                $temporary = $disk->path($directory.'/'.$lease.'.mp3');
                $provider->encode($sources, $temporary);
                if (!$owned()->exists()) { @unlink($temporary); return; }
                if (!$disk->move($directory.'/'.$lease.'.mp3', $directory.'/audio.mp3')) throw new \RuntimeException('storage_failed');
                $owned()->update(['status' => 'ready', 'error_code' => null, 'available_at' => null, 'updated_at' => now()]);
                foreach ($segments as $i => $_) $disk->delete($directory.'/part-'.$i.'.wav');
            }
        } catch (\Throwable $e) {
            if ($e->getCode() === 429) {
                $delay = LearningNarration::nextDay();
                DB::table('learning_audio_quota')->where('id', 1)->update(['blocked_until' => $delay]);
            } else {
                $code = in_array($e->getMessage(), ['not_configured', 'invalid_audio', 'invalid_mp3', 'encoding_failed', 'storage_failed']) ? $e->getMessage() : 'generation_failed';
                $owned()->update(['status' => 'error', 'error_code' => $code, 'updated_at' => now()]);
            }
        } finally {
            if ($delay) $owned()->update(['status' => 'pending', 'available_at' => $delay, 'updated_at' => now()]);
            $owned()->update(['lease' => null, 'lease_until' => null]);
        }
        if ($delay) $this->release(max(1, (int) now()->diffInSeconds($delay)));
    }
}
