<?php

use App\Models\User;
use Illuminate\Contracts\Http\Kernel;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Auth;
use Illuminate\Support\Facades\DB;

require __DIR__.'/../vendor/autoload.php';
putenv('CACHE_STORE=array');
$app = require __DIR__.'/../bootstrap/app.php';
$kernel = $app->make(Kernel::class);
$kernel->bootstrap();
$database = DB::connection()->getDatabaseName();
if (getenv('BACATEPAT_INTEGRATION_TEST') !== '1'
    || !str_contains($database, '_qa_')
    || (int) config('database.connections.mysql.port') !== 3308) {
    throw new RuntimeException('Refusing non-QA integration database.');
}

DB::beginTransaction();
$passed = 0;
$call = function (string $method, string $path, array $body = [], ?string $token = null, int $expected = 200) use ($kernel, &$passed) {
    Auth::forgetGuards();
    $headers = ['HTTP_ACCEPT' => 'application/json'];
    if ($token !== null) $headers['HTTP_AUTHORIZATION'] = 'Bearer '.$token;
    $request = Request::create('/api/v1/'.$path, $method, $body, [], [], $headers);
    $response = $kernel->handle($request);
    if ($response->getStatusCode() !== $expected) {
        $payload = json_decode($response->getContent(), true);
        $reason = is_array($payload) ? (string) ($payload['message'] ?? '') : '';
        throw new RuntimeException("$method $path returned {$response->getStatusCode()}, expected $expected. $reason");
    }
    $passed++;
    return json_decode($response->getContent(), true) ?? [];
};

try {
    foreach ([['demo.guru.rina', 'guru'], ['demo.siswa.andi', 'siswa']] as [$username, $role]) {
        $user = User::where('username', $username)->where('role', $role)->firstOrFail();
        $login = $call('POST', 'auth/login', ['username' => $username, 'password' => 'BacaTepatDemo26!', 'device_name' => 'qa-rate-test', 'role' => $role]);
        $token = $login['data']['token'] ?? throw new RuntimeException('Login response did not contain a token.');
        $call('GET', 'auth/me', [], $token);
        $call('GET', 'auth/learning-data', [], $token);
        if ($role === 'guru') {
            $call('GET', 'guru/dashboard', [], $token);
            $call('GET', 'guru/materi', [], $token);
            $call('GET', 'guru/soal', [], $token);
        } else {
            $call('GET', 'siswa/beranda', [], $token);
        }
        $wrongRole = $role === 'guru' ? 'siswa/beranda' : 'guru/dashboard';
        $call('GET', $wrongRole, [], $token, 403);
    }

    $adminRoutes = collect(app('router')->getRoutes())->filter(fn ($route) => str_starts_with($route->uri(), 'api/v1/admin/'));
    if ($adminRoutes->isNotEmpty()) throw new RuntimeException('Unexpected admin API routes; update this targeted test before proceeding.');
    echo "PASS $passed QA HTTP integration checks (guru/siswa login, dashboard, data, role access)\n";
    echo "SKIP admin login/dashboard: shared API currently defines no admin routes or admin login role\n";
} finally {
    DB::rollBack();
    Auth::forgetGuards();
}
