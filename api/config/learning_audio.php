<?php

return [
    'enabled' => env('GEMINI_TTS_ENABLED', false),
    'key' => env('GEMINI_API_KEY'),
    'ffmpeg' => env('GEMINI_TTS_FFMPEG', is_file(base_path('../tools/ffmpeg/bin/ffmpeg.exe'))
        ? base_path('../tools/ffmpeg/bin/ffmpeg.exe') : 'ffmpeg'),
];
