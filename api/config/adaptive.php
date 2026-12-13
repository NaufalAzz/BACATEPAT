<?php

return [
    'thresholds' => [
        'support' => (int) env('ADAPTIVE_SUPPORT_MAX', 39),
        'practice' => (int) env('ADAPTIVE_PRACTICE_MAX', 59),
        'developing' => (int) env('ADAPTIVE_DEVELOPING_MAX', 79),
        'good' => (int) env('ADAPTIVE_GOOD_MAX', 89),
    ],
];
