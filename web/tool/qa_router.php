<?php
// QA harness only: execute the existing Laravel application with isolated cache files.
if (getenv('APP_ENV') !== 'testing' || getenv('DB_PORT') !== '3308' || getenv('DB_DATABASE') !== 'bacatepat_qa_20261203') {
    http_response_code(503);
    exit('QA environment guard failed.');
}
define('LARAVEL_START', microtime(true));
require __DIR__.'/../../api/vendor/autoload.php';
$app = require __DIR__.'/../../api/bootstrap/app.php';
$app->afterBootstrapping(Illuminate\Foundation\Bootstrap\LoadConfiguration::class, function ($app) {
    $path = dirname(__DIR__).'/.cache/qa-api-cache';
    $app['config']->set('cache.stores.file.path', $path);
    $app['config']->set('cache.stores.file.lock_path', $path);
    $app['config']->set('cors.allowed_origins', ['http://127.0.0.1:8767', 'http://127.0.0.1:5174']);
    $app['config']->set('services.learning_ai.key', '');
    foreach (['policy_approved', 'delete_enabled', 'notify_enabled'] as $flag) {
        $app['config']->set('recordings.'.$flag, false);
    }
});
$app->handleRequest(Illuminate\Http\Request::capture());
