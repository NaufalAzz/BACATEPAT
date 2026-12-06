<?php

return [
    'enabled' => env('SUPERTONIC_PYTHON') || env('GEMINI_TTS_ENABLED', false),
    'supertonic_python' => env('SUPERTONIC_PYTHON'),
    'key' => env('GEMINI_API_KEY'),
    'ffmpeg' => env('GEMINI_TTS_FFMPEG', is_file(base_path('../tools/ffmpeg/bin/ffmpeg.exe'))
        ? base_path('../tools/ffmpeg/bin/ffmpeg.exe') : 'ffmpeg'),
];
