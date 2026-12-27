<?php

$api = $argv[1] ?? '';
if (PHP_VERSION_ID < 80300 || $api === '' || ! is_file($api.'/artisan') || ! is_file($api.'/.env')
    || ! is_file($api.'/vendor/autoload.php') || ! is_file($api.'/bootstrap/app.php')) {
    fwrite(STDERR, "PHP 8.3 and an existing Laravel install/.env are required.\n");
    exit(2);
}
foreach (['pdo_mysql', 'mbstring', 'openssl', 'json', 'fileinfo', 'ctype', 'tokenizer', 'xml'] as $extension) {
    if (! extension_loaded($extension)) {
        fwrite(STDERR, "Required PHP extension missing: {$extension}.\n");
        exit(3);
    }
}
try {
    require $api.'/vendor/autoload.php';
    $app = require $api.'/bootstrap/app.php';
    $app->make(\Illuminate\Contracts\Console\Kernel::class)->bootstrap();
    if (! config('app.key')) throw new RuntimeException('Laravel APP_KEY is not configured.');
    $version = (string) \Illuminate\Support\Facades\DB::selectOne('SELECT VERSION() AS version')->version;
    preg_match_all('/\d+(?:\.\d+){1,2}/', $version, $matches);
    $dbVersion = $matches[0] ? end($matches[0]) : null;
    if (stripos($version, 'mariadb') !== false) {
        $compatible = $dbVersion !== null && version_compare($dbVersion, '10.2.7', '>=');
    } else {
        $compatible = $dbVersion !== null && version_compare($dbVersion, '8.0.0', '>=');
    }
    if (! $compatible) throw new RuntimeException('Database must be MySQL 8.0+ or MariaDB 10.2.7+.');
    fwrite(STDOUT, 'Runtime compatible: PHP '.PHP_MAJOR_VERSION.'.'.PHP_MINOR_VERSION.'; '.(stripos($version, 'mariadb') !== false ? 'MariaDB' : 'MySQL')."; .env/key present; DB reachable.\n");
} catch (Throwable $failure) {
    fwrite(STDERR, "Laravel database compatibility check failed; inspect private server logs for details.\n");
    exit(4);
}
