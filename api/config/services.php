<?php

return [
    'learning_ai' => ['audio_model' => env('OPENAI_TRANSCRIPTION_MODEL', 'gpt-4o-mini-transcribe'), 'key' => env('OPENAI_API_KEY'), 'model' => env('OPENAI_TEXT_MODEL', 'gpt-4.1-mini'), 'url' => 'https://api.openai.com/v1'],
    'studio' => [
        'enabled' => env('DEEPSEEK_ENABLED', false),
        'live_approved' => env('DEEPSEEK_LIVE_REQUESTS_APPROVED', false),
        'key' => env('DEEPSEEK_API_KEY'),
        'url' => env('DEEPSEEK_BASE_URL', 'https://api.deepseek.com'),
        'model' => env('DEEPSEEK_MODEL'),
        'timeout' => (int) env('DEEPSEEK_TIMEOUT', 40),
        'max_output_tokens' => (int) env('DEEPSEEK_MAX_OUTPUT_TOKENS', 4000),
        'teacher_daily_limit' => (int) env('DEEPSEEK_TEACHER_DAILY_LIMIT', 20),
        'global_daily_limit' => (int) env('DEEPSEEK_GLOBAL_DAILY_LIMIT', 200),
    ],

    /*
    |--------------------------------------------------------------------------
    | Third Party Services
    |--------------------------------------------------------------------------
    |
    | This file is for storing the credentials for third party services such
    | as Mailgun, Postmark, AWS and more. This file provides the de facto
    | location for this type of information, allowing packages to have
    | a conventional file to locate the various service credentials.
    |
    */

    'postmark' => [
        'key' => env('POSTMARK_API_KEY'),
    ],

    'resend' => [
        'key' => env('RESEND_API_KEY'),
    ],

    'ses' => [
        'key' => env('AWS_ACCESS_KEY_ID'),
        'secret' => env('AWS_SECRET_ACCESS_KEY'),
        'region' => env('AWS_DEFAULT_REGION', 'us-east-1'),
    ],

    'slack' => [
        'notifications' => [
            'bot_user_oauth_token' => env('SLACK_BOT_USER_OAUTH_TOKEN'),
            'channel' => env('SLACK_BOT_USER_DEFAULT_CHANNEL'),
        ],
    ],

];
