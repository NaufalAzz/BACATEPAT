<?php

use App\Models\User;
use Illuminate\Contracts\Http\Kernel;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Http\UploadedFile;

require __DIR__.'/../vendor/autoload.php';
$app = require __DIR__.'/../bootstrap/app.php';
$kernel = $app->make(Kernel::class);
$kernel->bootstrap();
if (getenv('BACATEPAT_INTEGRATION_TEST') !== '1' || ! str_contains(DB::connection()->getDatabaseName(), '_qa_')) {
    throw new RuntimeException('Use the isolated QA database.');
}
$path = tempnam(sys_get_temp_dir(), 'bacatepat-qa-');
$originalPath = getenv('PATH');
DB::beginTransaction();
try {
    $user = User::where('username', 'demo.siswa.andi')->firstOrFail();
    DB::table('students')->where('user_id', $user->id)->update(['parent_consent' => true]);
    $token = $user->createToken('probe-qa')->plainTextToken;
    $pcm = str_repeat("\0", 32000);
    file_put_contents($path, 'RIFF'.pack('V', 36 + strlen($pcm)).'WAVEfmt '.pack('VvvVVvv', 16, 1, 1, 8000, 16000, 2, 16).'data'.pack('V', strlen($pcm)).$pcm);
    putenv('PATH=');
    $request = Request::create('/api/v1/siswa/rekaman', 'POST', ['soal_id' => 1, 'hasil_latihan_id' => 1], [],
        ['file' => new UploadedFile($path, 'qa.wav', 'audio/wav', null, true)],
        ['HTTP_ACCEPT' => 'application/json', 'HTTP_AUTHORIZATION' => 'Bearer '.$token]);
    $response = $kernel->handle($request);
    if ($response->getStatusCode() !== 503 || ! str_contains($response->getContent(), 'Layanan pemeriksaan audio')) {
        throw new RuntimeException('Missing ffprobe must return 503, got '.$response->getStatusCode().' '.$response->getContent());
    }
    echo "Missing FFprobe recovery passed (503; not invalid-user-audio 422).\n";
} finally {
    putenv('PATH='.$originalPath);
    DB::rollBack();
    unlink($path);
}
