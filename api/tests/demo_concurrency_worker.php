<?php

use App\Services\DemoWorkspace;
use Illuminate\Support\Facades\DB;

require __DIR__.'/../vendor/autoload.php';
$app = require __DIR__.'/../bootstrap/app.php';
$app->make(\Illuminate\Contracts\Console\Kernel::class)->bootstrap();
config(['database.connections.mysql.database' => $argv[1], 'cache.default' => 'array', 'demo.enabled' => true]);
DB::purge('mysql');
$pidFile = getenv('BACATEPAT_CONCURRENCY_PIDFILE');
if ($pidFile) file_put_contents($pidFile, getmypid().PHP_EOL, FILE_APPEND | LOCK_EX);
$queries = 0;
DB::listen(function () use (&$queries) { $queries++; });
$started = hrtime(true);
$memoryBefore = memory_get_usage(true);
try {
    $result = app(DemoWorkspace::class)->start('guru');
    echo json_encode(['ok' => true, 'elapsed_ms' => round((hrtime(true) - $started) / 1e6, 1),
        'queries' => $queries, 'peak_heap_bytes' => memory_get_peak_usage(true),
        'user_id' => (int) $result['user']->id, 'private_heap_bytes' => max(0, memory_get_peak_usage(true) - $memoryBefore)],
        JSON_THROW_ON_ERROR).PHP_EOL;
} catch (Throwable $failure) {
    fwrite(STDOUT, json_encode(['ok' => false, 'elapsed_ms' => round((hrtime(true) - $started) / 1e6, 1),
        'queries' => $queries, 'peak_heap_bytes' => memory_get_peak_usage(true), 'error' => $failure->getMessage()]).PHP_EOL);
    exit(1);
}
