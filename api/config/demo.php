<?php

return [
    'enabled' => (bool) env('DEMO_ENABLED', false),
    // Production/staging can point the isolated demo workspace at its own
    // curriculum owner without depending on a developer account name.
    'source_teacher_username' => trim((string) env('DEMO_SOURCE_TEACHER_USERNAME', 'rina.marlina')),
    'ttl_minutes' => max(10, min(240, (int) env('DEMO_SESSION_TTL_MINUTES', 60))),
    'max_active_sessions' => max(1, min(100, (int) env('DEMO_MAX_ACTIVE_SESSIONS', 20))),
    'requests_per_minute' => max(5, min(120, (int) env('DEMO_MAX_REQUESTS_PER_MINUTE', 30))),
    // The exhibition fixture itself contains 12 lessons and 80 reviewed questions.
    'max_created_materials' => max(1, min(20, (int) env('DEMO_MAX_CREATED_MATERIALS', 5))),
    'max_created_questions' => max(1, min(40, (int) env('DEMO_MAX_CREATED_QUESTIONS', 20))),
];
