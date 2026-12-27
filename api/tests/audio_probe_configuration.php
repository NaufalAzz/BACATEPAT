<?php

use Illuminate\Contracts\Console\Kernel;

require __DIR__.'/../vendor/autoload.php';
$app = require __DIR__.'/../bootstrap/app.php';
$app->make(Kernel::class)->bootstrap();
$probe = app(App\Services\AudioProbe::class);

config(['recordings.ffprobe_binary' => PHP_BINARY]);
if ($probe->binary() !== (realpath(PHP_BINARY) ?: PHP_BINARY)) {
    throw new RuntimeException('An explicitly configured executable path was not selected.');
}
config(['recordings.ffprobe_binary' => __DIR__.'/missing-ffprobe']);
if ($probe->binary() !== null) {
    throw new RuntimeException('An invalid configured path was not rejected.');
}
echo "PASS configured FFprobe path and invalid-path rejection\n";
