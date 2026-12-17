<?php

namespace App\Http\Controllers;

use App\Services\LearningNarration;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Storage;

class LearningAudioController
{
    public function show(Request $request, string $kind, int $id, string $part, LearningNarration $audio)
    {
        $user = $request->user();
        abort_unless($user->status === 'aktif', 403);
        if (in_array($kind, ['practice', 'diagnostic'])) {
            abort_unless($user->role === 'siswa', 403);
            $attempt = $request->validate(['attempt' => 'required|integer|min:1'])['attempt'];
            $row = DB::table($kind.'_attempt_answers as a')
                ->join($kind.'_attempts as t', 't.id', '=', 'a.'.$kind.'_attempt_id')
                ->join('students as s', 's.id', '=', 't.student_id')
                ->where('s.user_id', $user->id)->where('s.status', 'aktif')
                ->where('t.id', $attempt)->where('a.question_id', $id)->first(['a.prompt_snapshot', 'a.stimulus_text_snapshot']);
            abort_unless($row, 404);
            abort_unless(in_array($part, ['instruction', 'question']), 404);
            $text = $part === 'instruction' ? $row->prompt_snapshot : ($row->stimulus_text_snapshot ?? '');
        } else {
            abort_unless(in_array($kind, ['material', 'question']), 404);
            $query = DB::table($kind === 'material' ? 'materials' : 'questions');
            if ($user->role === 'guru') {
                $query->where('teacher_id', $user->id);
            } else {
                $teacher = DB::table('students as s')->join('classes as c', 'c.id', '=', 's.current_class_id')
                    ->where('s.user_id', $user->id)->where('s.status', 'aktif')->where('c.status', 'aktif')->value('c.teacher_id');
                abort_unless($teacher, 403);
                $query->where('teacher_id', $teacher);
                if ($kind === 'material') $query = app(\App\Services\MaterialLibrary::class)->accessible(DB::table('students')->where('user_id',$user->id)->value('id')); 
                else $query->where('review_status', 'approved')->whereIn('usage_scope', ['practice', 'both'])
                    ->whereIn('material_id', app(\App\Services\MaterialLibrary::class)->accessible(DB::table('students')->where('user_id',$user->id)->value('id'))->select('id'));
            }
            $row = $query->where('id', $id)->firstOrFail();
            if ($kind === 'material' && $part === 'animation') {
                $ref = (string) $request->query('ref', '');
                abort_unless(preg_match('/^[a-f0-9]{64}$/D', $ref), 404);
                try {
                    $blocks = json_decode($row->content_blocks ?? '[]', true, 512, JSON_THROW_ON_ERROR);
                } catch (\JsonException) {
                    abort(404);
                }
                $step = null;
                foreach (is_array($blocks) ? $blocks : [] as $block) {
                    if (($block['jenis'] ?? null) !== 'animation' || !is_array($block['steps'] ?? null)) continue;
                    foreach ($block['steps'] as $candidate) {
                        $audioRef = $candidate['audio_ref'] ?? null;
                        if (($audioRef['provider'] ?? null) === 'supertonic-3' &&
                            ($audioRef['hash'] ?? null) === $ref) {
                            $step = $candidate;
                            break 2;
                        }
                    }
                }
                $text = is_string($step['caption'] ?? null) ? $step['caption'] : '';
                abort_unless($text !== '' && hash_equals(LearningNarration::supertonicHash($text), $ref), 404);
                $stored = DB::table('learning_audio')->where('hash', $ref)->first();
                abort_unless($stored && hash_equals((string) $stored->text, $text), 404);
                $path = 'learning-audio/'.$ref.'/audio.mp3';
                $available = $stored->status === 'ready' && Storage::disk('local')->exists($path);
                $state = ['status' => $available ? 'ready' : (in_array($stored->status, ['pending', 'processing']) ? 'pending' : 'unavailable')];
                if ($available) $state['version'] = $ref;
                if (!$request->boolean('file')) return ['data' => $state];
                abort_unless($available && hash_equals($ref, (string) $request->query('version')), 409, 'Audio langkah belum tersedia.');
                return response()->file(Storage::disk('local')->path($path),
                    ['Content-Type' => 'audio/mpeg', 'Cache-Control' => 'private, no-store', 'X-Content-Type-Options' => 'nosniff']);
            }
            abort_unless($kind === 'material' ? $part === 'content' : in_array($part, ['instruction', 'question']), 404);
            $text = $kind === 'material' ? $row->content : ($part === 'instruction' ? $row->prompt : ($row->stimulus_text ?? ''));
        }
        if (!$request->boolean('file') && config('learning_audio.supertonic_python')) $audio->ensure($text);
        $state = $audio->status($text);
        if (!$request->boolean('file')) return ['data' => $state];
        abort_unless($state['status'] === 'ready', 409, 'Audio belum tersedia.');
        abort_unless(hash_equals($state['version'], (string) $request->query('version')), 409, 'Teks berubah. Muat audio kembali.');
        return response()->file(Storage::disk('local')->path('learning-audio/'.$state['version'].'/audio.mp3'),
            ['Content-Type' => 'audio/mpeg', 'Cache-Control' => 'private, no-store', 'X-Content-Type-Options' => 'nosniff']);
    }
}
