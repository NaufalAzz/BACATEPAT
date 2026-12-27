<?php

namespace App\Services;

use Symfony\Component\Process\ExecutableFinder;

class AudioProbe
{
    public function binary(): ?string
    {
        $configured = trim((string) config('recordings.ffprobe_binary', ''));
        if ($configured === '') {
            return (new ExecutableFinder())->find('ffprobe');
        }

        if (strpbrk($configured, '/\\') !== false) {
            return is_file($configured) && is_executable($configured)
                ? (realpath($configured) ?: $configured)
                : null;
        }

        return (new ExecutableFinder())->find($configured);
    }
}
