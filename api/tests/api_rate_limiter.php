<?php

use Illuminate\Cache\ArrayStore;
use Illuminate\Cache\RateLimiter;
use Illuminate\Cache\RateLimiting\Limit;
use Illuminate\Cache\Repository;
use Illuminate\Http\Request;
use Illuminate\Routing\Middleware\ThrottleRequests;

require __DIR__.'/../vendor/autoload.php';
$app = require __DIR__.'/../bootstrap/app.php';
$app->make(Illuminate\Contracts\Console\Kernel::class)->bootstrap();

$registered = app(Illuminate\Cache\RateLimiter::class);
$cache = new Repository(new ArrayStore);
$testLimiter = new RateLimiter($cache);
foreach (['api', 'login'] as $name) {
    $definition = $registered->limiter($name);
    if (!$definition) throw new RuntimeException("Missing named limiter: $name");
    $testLimiter->for($name, $definition);
}
$middleware = new ThrottleRequests($testLimiter);
$user = new class {
    public function getAuthIdentifier(): int { return 987654321; }
};
$request = Request::create('/api/v1/auth/me', 'GET', [], [], [], ['REMOTE_ADDR' => '192.0.2.10']);
$request->setUserResolver(fn () => $user);
$legacyKey = sha1((string) $user->getAuthIdentifier());
$cache->put($legacyKey, 60, 430270);
$cache->put($legacyKey.':timer', time() + 430170, 430270);

try {
    $middleware->handle($request, fn () => response()->noContent(), '60', '1');
    throw new RuntimeException('Legacy limiter did not reproduce the stale 429.');
} catch (Illuminate\Http\Exceptions\ThrottleRequestsException $e) {
    $legacyRetry = (int) $e->getHeaders()['Retry-After'];
    if ($legacyRetry < 430160 || $legacyRetry > 430180) throw new RuntimeException('Legacy Retry-After reproduction was unexpected.');
}

$response = $middleware->handle($request, fn () => response()->noContent(), 'api');
if ($response->getStatusCode() !== 204) throw new RuntimeException('Namespaced API limiter inherited the legacy lockout.');

for ($attempt = 1; $attempt < 60; $attempt++) {
    $response = $middleware->handle($request, fn () => response()->noContent(), 'api');
    if ($response->getStatusCode() !== 204) throw new RuntimeException("API request $attempt was throttled early.");
}
try {
    $middleware->handle($request, fn () => response()->noContent(), 'api');
    throw new RuntimeException('API limiter did not enforce its 60/minute limit.');
} catch (Illuminate\Http\Exceptions\ThrottleRequestsException $e) {
    $retry = (int) $e->getHeaders()['Retry-After'];
    if ($retry < 1 || $retry > 60) throw new RuntimeException('API Retry-After is outside the configured 60-second window.');
}

$login = $registered->limiter('login')(Request::create('/api/v1/auth/login', 'POST', ['username' => 'QA-NAME']));
if (count($login) !== 2 || $login[0]->maxAttempts !== 5 || $login[1]->maxAttempts !== 60) {
    throw new RuntimeException('Login rate limits changed unexpectedly.');
}
$apiKey = $registered->limiter('api')($request)->key;
if ($apiKey === $login[0]->key || $apiKey === $login[1]->key) throw new RuntimeException('API and login limiter keys collided.');

$loginRequest = function (string $username, string $ip = '192.0.2.11') {
    return Request::create('/api/v1/auth/login', 'POST', ['username' => $username], [], [], ['REMOTE_ADDR' => $ip]);
};
for ($attempt = 1; $attempt <= 5; $attempt++) {
    $response = $middleware->handle($loginRequest('teacher'), fn () => response()->noContent(), 'login');
    if ($response->getStatusCode() !== 204) throw new RuntimeException('Login was throttled before five attempts.');
}
try {
    $middleware->handle($loginRequest('teacher'), fn () => response()->noContent(), 'login');
    throw new RuntimeException('Login username limiter did not block the sixth attempt.');
} catch (Illuminate\Http\Exceptions\ThrottleRequestsException $e) {
    $retry = (int) $e->getHeaders()['Retry-After'];
    if ($retry < 1 || $retry > 60) throw new RuntimeException('Login Retry-After is outside the configured 60-second window.');
}
for ($attempt = 1; $attempt <= 60; $attempt++) {
    $response = $middleware->handle($loginRequest('ip-test-'.$attempt, '192.0.2.12'), fn () => response()->noContent(), 'login');
    if ($response->getStatusCode() !== 204) throw new RuntimeException('Login IP limit was reached before 60 attempts.');
}
try {
    $middleware->handle($loginRequest('ip-test-last', '192.0.2.12'), fn () => response()->noContent(), 'login');
    throw new RuntimeException('Login IP limiter did not block the 61st attempt.');
} catch (Illuminate\Http\Exceptions\ThrottleRequestsException $e) {
    if ((int) $e->getHeaders()['Retry-After'] > 60) throw new RuntimeException('Login IP Retry-After is invalid.');
}

echo "PASS legacy 430170s timer reproduced; namespaced API access independent\n";
echo "PASS API limit remains 60/minute with Retry-After <= 60s\n";
echo "PASS login still blocks attempt 6 per username and attempt 61 per IP\n";
