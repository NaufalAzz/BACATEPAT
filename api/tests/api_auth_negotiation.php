<?php

use Illuminate\Contracts\Http\Kernel;
use Illuminate\Http\Request;

require __DIR__.'/../vendor/autoload.php';
putenv('CACHE_STORE=array');
$app = require __DIR__.'/../bootstrap/app.php';
$kernel = $app->make(Kernel::class);
$kernel->bootstrap();

foreach ([[], ['HTTP_ACCEPT' => 'application/json']] as $headers) {
    $response = $kernel->handle(Request::create(
        '/api/v1/guru/dashboard', 'GET', [], [], [], $headers,
    ));
    $payload = json_decode($response->getContent(), true);
    if ($response->getStatusCode() !== 401 || !is_array($payload) || !isset($payload['message'])) {
        throw new RuntimeException('Unauthenticated API request must return HTTP 401 JSON.');
    }
}

echo "PASS API authentication response is JSON 401 with and without Accept.\n";
