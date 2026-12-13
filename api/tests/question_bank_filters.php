<?php

use App\Models\User;
use Illuminate\Contracts\Http\Kernel;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Auth;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Http;

require __DIR__.'/../vendor/autoload.php';
$app = require __DIR__.'/../bootstrap/app.php';
$app->booting(fn () => config(['cache.default' => 'array', 'cache.limiter' => 'array']));
$kernel = $app->make(Kernel::class);
$kernel->bootstrap();
if (getenv('BACATEPAT_INTEGRATION_TEST') !== '1' || !str_contains(DB::connection()->getDatabaseName(), '_qa_')) {
    throw new RuntimeException('Isolated QA database required.');
}
config(['cache.default' => 'array', 'learning_audio.enabled' => false, 'services.learning_ai.key' => null]);
Http::preventStrayRequests();
$checks = 0;
$studentDataBaseline = collect(['practice_attempts', 'diagnostic_attempts', 'voice_recordings', 'material_completions'])
    ->mapWithKeys(fn ($table) => [$table => DB::table($table)->count()]);
DB::beginTransaction();
try {
    $users = [];
    foreach (['teacher', 'other', 'student'] as $kind) {
        $id = DB::table('users')->insertGetId([
            'name' => 'QA '.$kind,
            'username' => 'qa.questions.'.$kind,
            'password_hash' => Hash::make('QA-only-password'),
            'role' => $kind === 'student' ? 'siswa' : 'guru',
            'status' => 'aktif',
        ]);
        $users[$kind] = User::findOrFail($id);
    }
    $login = $kernel->handle(Request::create('/api/v1/auth/login', 'POST', [
        'username' => 'qa.questions.teacher', 'password' => 'QA-only-password',
        'device_name' => 'qa-question-test',
    ], [], [], ['HTTP_ACCEPT' => 'application/json']));
    if ($login->getStatusCode() !== 200) throw new RuntimeException('QA teacher login failed.');
    $checks++;
    $tokens = [];
    foreach ($users as $kind => $user) $tokens[$kind] = $user->createToken('qa-questions')->plainTextToken;
    $call = function (string $kind, string $method, string $route, array $body = [], int $expected = 200) use ($kernel, $tokens, &$checks): array {
        Auth::forgetGuards();
        $request = Request::create('/api/v1/'.$route, $method, $body, [], [], [
            'HTTP_ACCEPT' => 'application/json',
            'HTTP_AUTHORIZATION' => 'Bearer '.$tokens[$kind],
        ]);
        $response = $kernel->handle($request);
        $data = json_decode($response->getContent(), true) ?? [];
        if ($response->getStatusCode() !== $expected) {
            throw new RuntimeException("$method $route: expected $expected, got {$response->getStatusCode()} (".($data['message'] ?? '').')');
        }
        $checks++;
        return $data;
    };
    $asset = '10000000-0000-4000-8000-000000000091';
    DB::table('learning_attachments')->insert([
        'id' => $asset, 'teacher_id' => $users['teacher']->id, 'path' => 'qa-only',
        'mime' => 'audio/mpeg', 'name' => 'QA-only', 'size' => 1,
    ]);
    $variants = [
        'pilihan_ganda' => ['opsi_jawaban' => ['Buku', 'Bola'], 'kunci_jawaban' => 'Buku'],
        'baca_lisan' => ['teks_target' => 'Baca kata buku.'],
        'jawaban_singkat' => ['penilaian' => ['jawaban' => ['Buku']]],
        'esai' => ['penilaian' => ['rubrik' => 'Kejelasan bacaan', 'contoh_jawaban' => 'Buku']],
        'pemahaman_audio' => ['opsi_jawaban' => ['Buku', 'Bola'], 'kunci_jawaban' => 'Buku', 'penilaian' => ['audio_id' => $asset]],
        'susun_kata' => ['penilaian' => ['jawaban' => ['Ibu membaca buku']]],
        'menjodohkan' => ['penilaian' => ['pasangan' => [['kiri' => 'A', 'kanan' => 'Apel'], ['kiri' => 'B', 'kanan' => 'Buku']]]],
        'benar_salah' => ['kunci_jawaban' => 'Benar'],
    ];
    $ids = [];
    foreach ($variants as $type => $extra) {
        $payload = $extra + ['aspek' => 'kata', 'tingkat_kesulitan' => 1, 'tipe' => $type, 'penggunaan' => 'latihan', 'pertanyaan' => 'QA '.$type];
        $id = $call('teacher', 'POST', 'guru/soal', $payload, 201)['data']['id'];
        $ids[] = $id;
        $call('teacher', 'GET', 'guru/soal/'.$id);
        $call('teacher', 'PUT', 'guru/soal/'.$id, array_replace($payload, ['pertanyaan' => 'QA revisi '.$type]));
    }
    $call('teacher', 'PATCH', 'guru/soal/'.$ids[0].'/review', ['status_review' => 'disetujui']);
    $call('teacher', 'PATCH', 'guru/soal/'.$ids[1].'/review', ['status_review' => 'ditolak']);
    $call('teacher', 'PATCH', 'guru/soal/'.$ids[2].'/review', ['status_review' => 'nonaktif']);
    $all = $call('teacher', 'GET', 'guru/soal?tipe=multiple_choice&tingkat_kesulitan=1&penggunaan=practice');
    if (($all['status_counts']['approved'] ?? 0) !== 1 || count($all['data']) !== 1) throw new RuntimeException('Filtered status counts incorrect.');
    $draft = $call('teacher', 'GET', 'guru/soal?status_review=draft');
    if (count($draft['data']) !== 5 || ($draft['status_counts']['approved'] ?? 0) !== 1 || ($draft['status_counts']['rejected'] ?? 0) !== 1 || ($draft['status_counts']['inactive'] ?? 0) !== 1) throw new RuntimeException('Draft filter/count mismatch.');
    foreach (['approved', 'rejected', 'inactive'] as $status) {
        $filtered = $call('teacher', 'GET', 'guru/soal?status_review='.$status);
        if (count($filtered['data']) !== 1 || ($filtered['status_counts']['draft'] ?? 0) !== 5) throw new RuntimeException($status.' filter/count mismatch.');
    }
    foreach (['multiple_choice', 'oral_reading', 'short_answer', 'essay', 'audio_comprehension', 'word_arrangement', 'matching', 'true_false'] as $type) {
        $filtered = $call('teacher', 'GET', 'guru/soal?tipe='.$type);
        if (count($filtered['data']) !== 1 || $filtered['data'][0]['question_type'] !== $type) throw new RuntimeException($type.' type filter mismatch.');
    }
    $search = $call('teacher', 'GET', 'guru/soal?q=QA%20revisi%20menjodohkan');
    if (count($search['data']) !== 1) throw new RuntimeException('Search mismatch.');
    for ($i = 0; $i < 31; $i++) {
        DB::table('questions')->insert([
            'teacher_id' => $users['teacher']->id, 'aspect_code' => 'kata',
            'level' => 1, 'question_type' => 'short_answer', 'usage_scope' => 'practice',
            'prompt' => 'QA pagination '.$i, 'review_status' => 'draft',
        ]);
    }
    $secondPage = $call('teacher', 'GET', 'guru/soal?status_review=draft&page=2');
    if (count($secondPage['data']) !== 6 || ($secondPage['status_counts']['draft'] ?? 0) !== 36) {
        throw new RuntimeException('Filtered pagination/count mismatch.');
    }
    $call('other', 'GET', 'guru/soal');
    $other = $call('other', 'GET', 'guru/soal/'.$ids[0], [], 404);
    $student = $call('student', 'GET', 'guru/soal', [], 403);
    if (count($call('other', 'GET', 'guru/soal')['data']) !== 0) throw new RuntimeException('Cross-teacher question leaked.');
    foreach (['practice_attempts', 'diagnostic_attempts', 'voice_recordings', 'material_completions'] as $table) {
        if (DB::table($table)->count() !== $studentDataBaseline[$table]) throw new RuntimeException('Teacher question workflow created student data in '.$table);
    }
    echo "PASS: $checks focused API checks across eight question types, filters, status counts, ownership, and role access.\n";
} finally {
    DB::rollBack();
}
