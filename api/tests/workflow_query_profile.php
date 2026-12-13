<?php

use App\Models\User;
use Illuminate\Contracts\Http\Kernel;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Auth;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Http;

require __DIR__.'/../vendor/autoload.php';
$app = require __DIR__.'/../bootstrap/app.php';
$kernel = $app->make(Kernel::class);
$kernel->bootstrap();
if (getenv('BACATEPAT_INTEGRATION_TEST') !== '1' || !str_contains(DB::connection()->getDatabaseName(), '_qa_')) {
    throw new RuntimeException('Isolated QA database required.');
}
config(['cache.default' => 'array', 'learning_audio.enabled' => false]);
Http::preventStrayRequests();
$teacher = User::where('role', 'guru')->firstOrFail();
$student = User::where('role', 'siswa')->firstOrFail();
$queryCount = 0;
$measuring = false;
DB::listen(function () use (&$queryCount, &$measuring) {
    if ($measuring) $queryCount++;
});

DB::beginTransaction();
try {
    $tokens = [
        'guru' => $teacher->createToken('performance-qa')->plainTextToken,
        'siswa' => $student->createToken('performance-qa')->plainTextToken,
    ];
    foreach (['guru/dashboard', 'guru/materi', 'guru/soal', 'guru/tugas', 'siswa/beranda', 'siswa/materi', 'siswa/adaptif', 'siswa/tugas'] as $path) {
        $role = explode('/', $path)[0];
        Auth::forgetGuards();
        $request = Request::create('/api/v1/'.$path, 'GET', [], [], [], [
            'HTTP_ACCEPT' => 'application/json', 'HTTP_AUTHORIZATION' => 'Bearer '.$tokens[$role],
        ]);
        $queryCount = 0;
        $measuring = true;
        $start = hrtime(true);
        $response = $kernel->handle($request);
        $milliseconds = (hrtime(true) - $start) / 1e6;
        $measuring = false;
        echo "$path status={$response->getStatusCode()} queries=$queryCount bytes=".strlen($response->getContent()).' ms='.round($milliseconds, 2).PHP_EOL;
        if ($response->getStatusCode() !== 200) throw new RuntimeException("$path failed");
        $kernel->terminate($request, $response);
    }
} finally {
    DB::rollBack();
    Auth::forgetGuards();
}
