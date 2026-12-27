<?php

return [
    'ffprobe_binary' => env('RECORDINGS_FFPROBE_BINARY'),
    'policy_approved' => env('RECORDING_RETENTION_APPROVED', false),
    'delete_enabled' => env('RECORDING_RETENTION_DELETE_ENABLED', false),
    'notify_enabled' => env('RECORDING_RETENTION_NOTIFY_ENABLED', false),
    'pending_days' => env('RECORDING_PENDING_DAYS', 30),
    'reviewed_mode' => env('RECORDING_REVIEWED_MODE', 'teacher'),
    'reviewed_days' => env('RECORDING_REVIEWED_DAYS', 30),
    'notice_days' => env('RECORDING_NOTICE_DAYS', 7),
];
