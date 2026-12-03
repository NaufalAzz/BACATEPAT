<?php

use Illuminate\Contracts\Console\Kernel;
use Illuminate\Support\Facades\Artisan;
use Illuminate\Support\Facades\DB;

require __DIR__.'/../../api/vendor/autoload.php';
$app = require __DIR__.'/../../api/bootstrap/app.php';
$app->make(Kernel::class)->bootstrap();
$name = 'bacatepat_qa_20261203';
if (getenv('BACATEPAT_INTEGRATION_TEST') !== '1') {
    throw new RuntimeException('Explicit test environment required.');
}
if ($argv[1] === 'prepare') {
    $pdo = DB::connection()->getPdo();
    $exists = $pdo->query("SHOW DATABASES LIKE '$name'")->fetchColumn();
    if ($exists) {
        throw new RuntimeException('Test database already exists; refusing to overwrite.');
    }
    $pdo->exec("CREATE DATABASE `$name` CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci");
    config(['database.connections.mysql.database' => $name]);
    DB::purge('mysql');
    if (DB::selectOne('SELECT DATABASE() AS name')->name !== $name) {
        throw new RuntimeException('Wrong database.');
    }
    Artisan::call('migrate', ['--force' => true]);
    echo Artisan::output();
    Artisan::call('db:seed', ['--force' => true]);
    echo Artisan::output();
    echo "Isolated QA database prepared: $name\n";
} else {
    throw new RuntimeException('Unsupported command.');
}
