<?php

namespace App\Services;

use Illuminate\Support\Facades\Http;
use RuntimeException;
use Symfony\Component\Process\Process;

class GeminiNarrator
{
    public const MODEL = 'gemini-3.8-flash-tts';
    public const VOICE = 'Achernar';
    public const STYLE = 'Native Indonesian accent, warm and gentle adult female Indonesian teacher, patient and friendly, clear articulation, calm natural reading pace for beginner children, natural sentence intonation, clean speech without extra vocalizations.';

    public function generate(string $text): string
    {
        $response = Http::connectTimeout(10)->timeout(120)->withHeaders(['x-goog-api-key' => config('learning_audio.key')])
            ->post('https://generativelanguage.googleapis.com/v1beta/interactions', [
                'model' => self::MODEL,
                'input' => [['type' => 'user_input', 'content' => [['type' => 'text', 'text' => $text,
                    'annotations' => [['type' => 'speech_metadata', 'style' => self::STYLE]]]]]],
                'response_format' => ['type' => 'audio'],
                'generation_config' => ['speech_config' => [['voice' => self::VOICE]]],
                'store' => false,
            ]);
        if ($response->status() === 429) throw new RuntimeException('quota', 429);
        if (!$response->successful()) throw new RuntimeException('provider_error');
        $audio = null;
        foreach ($response->json('steps', []) as $step) {
            foreach ($step['content'] ?? [] as $part) {
                if (($part['type'] ?? '') === 'audio' && isset($part['data'])) $audio = base64_decode($part['data'], true);
            }
        }
        if (!is_string($audio) || strlen($audio) < 44 || substr($audio, 0, 4) !== 'RIFF' || substr($audio, 8, 4) !== 'WAVE') {
            throw new RuntimeException('invalid_audio');
        }
        return $audio;
    }

    public function encode(array $sources, string $destination): void
    {
        $command = [config('learning_audio.ffmpeg'), '-nostdin', '-v', 'error', '-y'];
        foreach ($sources as $path) array_push($command, '-i', $path);
        if (count($sources) > 1) array_push($command, '-filter_complex', 'concat=n='.count($sources).':v=0:a=1');
        array_push($command, '-map_metadata', '-1', '-codec:a', 'libmp3lame', '-b:a', '192k', $destination);
        $process = new Process($command);
        $process->setTimeout(40)->run();
        if (!$process->isSuccessful() || !is_file($destination) || filesize($destination) < 100) throw new RuntimeException('encoding_failed');
        $check = new Process([config('learning_audio.ffmpeg'), '-nostdin', '-v', 'error', '-xerror', '-i', $destination, '-f', 'null', '-']);
        $check->setTimeout(40)->run();
        if (!$check->isSuccessful()) throw new RuntimeException('invalid_mp3');
    }
}
