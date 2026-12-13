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
DB::beginTransaction();
try {
    $teacher = User::where('role', 'guru')->firstOrFail();
    $student = User::where('role', 'siswa')->firstOrFail();
    $teacherToken = $teacher->createToken('security-qa')->plainTextToken;
    $studentToken = $student->createToken('security-qa')->plainTextToken;
    $call = function (string $path, ?string $token = null) use ($kernel): int {
        Auth::forgetGuards();
        $headers = ['HTTP_ACCEPT' => 'application/json'];
        if ($token) $headers['HTTP_AUTHORIZATION'] = 'Bearer '.$token;
        $response = $kernel->handle(Request::create($path, 'GET', [], [], [], $headers));
        return $response->getStatusCode();
    };
    $checks = [
        ['teacher login', $call('/api/v1/auth/me', $teacherToken), 200],
        ['student login', $call('/api/v1/auth/me', $studentToken), 200],
        ['student blocked from teacher', $call('/api/v1/guru/dashboard', $studentToken), 403],
        ['teacher blocked from student', $call('/api/v1/siswa/beranda', $teacherToken), 403],
        ['anonymous denied', $call('/api/v1/auth/me'), 401],
        ['private recording URL denied', $call('/storage/recordings/security-qa.wav'), 403],
    ];
    foreach ([
        'non-audio upload' => Illuminate\Http\UploadedFile::fake()->createWithContent('invalid.wav', '<script>alert(1)</script>'),
        'oversized upload' => Illuminate\Http\UploadedFile::fake()->create('large.wav', 5121, 'audio/wav'),
    ] as $name => $file) {
        Auth::forgetGuards();
        $response = $kernel->handle(Request::create('/api/v1/siswa/rekaman', 'POST',
            ['soal_id' => 1, 'hasil_latihan_id' => 1], [], ['file' => $file],
            ['HTTP_ACCEPT' => 'application/json', 'HTTP_AUTHORIZATION' => 'Bearer '.$studentToken]));
        $checks[] = [$name, $response->getStatusCode(), 422];
    }
    $teacher->tokens()->where('name', 'security-qa')->update(['expires_at' => now()->subSecond()]);
    $checks[] = ['expired token denied', $call('/api/v1/auth/me', $teacherToken), 401];
    $student->tokens()->where('name', 'security-qa')->delete();
    $checks[] = ['revoked token denied', $call('/api/v1/auth/me', $studentToken), 401];
    foreach ($checks as [$name, $actual, $expected]) {
        if ($actual !== $expected) throw new RuntimeException("$name: expected $expected, got $actual");
    }
    echo 'PASS '.count($checks).' security checks'.PHP_EOL;
} finally {
    DB::rollBack();
    Auth::forgetGuards();
}
