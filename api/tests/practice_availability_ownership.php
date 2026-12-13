<?php

use App\Models\User;
use Illuminate\Contracts\Http\Kernel;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Auth;
use Illuminate\Support\Facades\DB;

require __DIR__.'/../vendor/autoload.php';
$app = require __DIR__.'/../bootstrap/app.php';
$kernel = $app->make(Kernel::class);
$kernel->bootstrap();
if (getenv('BACATEPAT_INTEGRATION_TEST') !== '1' || !str_contains(DB::connection()->getDatabaseName(), '_qa_')) {
    throw new RuntimeException('Isolated QA database required.');
}
config(['cache.default' => 'array', 'learning_audio.enabled' => false]);
DB::beginTransaction();
try {
    $student = DB::table('students')->whereNotNull('current_class_id')->firstOrFail();
    $class = DB::table('classes')->find($student->current_class_id);
    $template = DB::table('materials')->firstOrFail();
    $material = (array) $template;
    unset($material['id']);
    $material['teacher_id'] = $class->teacher_id;
    $material['title'] = 'AAA QA foreign question';
    $material['status'] = 'active';
    $materialId = DB::table('materials')->insertGetId($material);

    $foreignTeacher = DB::table('users')->insertGetId(['name' => 'QA Foreign Teacher',
        'username' => 'qa.foreign.practice', 'password_hash' => bcrypt('qa-only'), 'role' => 'guru']);
    $question = (array) DB::table('questions')->firstOrFail();
    unset($question['id']);
    $question['teacher_id'] = $foreignTeacher;
    $question['material_id'] = $materialId;
    $question['aspect_code'] = $material['aspect_code'];
    $question['level'] = $material['level'];
    $question['review_status'] = 'approved';
    $question['usage_scope'] = 'practice';
    $question['question_type'] = 'multiple_choice';
    DB::table('questions')->insert($question);

    $token = User::findOrFail($student->user_id)->createToken('qa-practice-ownership')->plainTextToken;
    Auth::forgetGuards();
    $response = $kernel->handle(Request::create('/api/v1/siswa/latihan', 'GET', [], [], [],
        ['HTTP_ACCEPT' => 'application/json', 'HTTP_AUTHORIZATION' => 'Bearer '.$token]));
    if ($response->getStatusCode() !== 200) throw new RuntimeException('Practice list returned '.$response->getStatusCode());
    $ids = collect(json_decode($response->getContent(), true)['data'] ?? [])->pluck('materi_id')->all();
    if (in_array($materialId, $ids, true)) throw new RuntimeException('Foreign-teacher question exposed an unavailable practice material.');
    Auth::forgetGuards();
    $response = $kernel->handle(Request::create('/api/v1/siswa/materi/'.$materialId, 'GET', [], [], [],
        ['HTTP_ACCEPT' => 'application/json', 'HTTP_AUTHORIZATION' => 'Bearer '.$token]));
    if ($response->getStatusCode() !== 200 || (json_decode($response->getContent(), true)['data']['practice_available'] ?? true)) {
        throw new RuntimeException('Material detail advertises a foreign-teacher practice question.');
    }
    DB::table('students')->where('id', $student->id)->update(['parent_consent' => false]);
    $oralMaterial = $material;
    $oralMaterial['title'] = 'AAB QA oral without consent';
    $oralId = DB::table('materials')->insertGetId($oralMaterial);
    $oralQuestion = $question;
    $oralQuestion['teacher_id'] = $class->teacher_id;
    $oralQuestion['material_id'] = $oralId;
    $oralQuestion['question_type'] = 'oral_reading';
    $oralQuestion['target_text'] = 'Baca buku.';
    DB::table('questions')->insert($oralQuestion);
    Auth::forgetGuards();
    $response = $kernel->handle(Request::create('/api/v1/siswa/latihan', 'GET', [], [], [],
        ['HTTP_ACCEPT' => 'application/json', 'HTTP_AUTHORIZATION' => 'Bearer '.$token]));
    $ids = collect(json_decode($response->getContent(), true)['data'] ?? [])->pluck('materi_id')->all();
    if (in_array($oralId, $ids, true)) throw new RuntimeException('Oral-only exercise exposed to student without recording consent.');
    Auth::forgetGuards();
    $response = $kernel->handle(Request::create('/api/v1/siswa/materi/'.$oralId, 'GET', [], [], [],
        ['HTTP_ACCEPT' => 'application/json', 'HTTP_AUTHORIZATION' => 'Bearer '.$token]));
    if ($response->getStatusCode() !== 200 || (json_decode($response->getContent(), true)['data']['practice_available'] ?? true)) {
        throw new RuntimeException('Material detail advertises oral-only practice without consent.');
    }
    Auth::forgetGuards();
    $response = $kernel->handle(Request::create('/api/v1/siswa/latihan/mulai', 'POST',
        ['materi_id' => $oralId, 'jenis_soal' => 'baca_lisan'], [], [],
        ['HTTP_ACCEPT' => 'application/json', 'HTTP_AUTHORIZATION' => 'Bearer '.$token]));
    if ($response->getStatusCode() !== 403) throw new RuntimeException('Oral session without consent returned '.$response->getStatusCode());
    $writtenQuestion = $question;
    $writtenQuestion['teacher_id'] = $class->teacher_id;
    $writtenQuestion['material_id'] = $oralId;
    DB::table('questions')->insert($writtenQuestion);
    Auth::forgetGuards();
    $response = $kernel->handle(Request::create('/api/v1/siswa/latihan', 'GET', [], [], [],
        ['HTTP_ACCEPT' => 'application/json', 'HTTP_AUTHORIZATION' => 'Bearer '.$token]));
    $ids = collect(json_decode($response->getContent(), true)['data'] ?? [])->pluck('materi_id')->all();
    if (!in_array($oralId, $ids, true)) throw new RuntimeException('Available written practice was hidden with recording consent absent.');
    Auth::forgetGuards();
    $response = $kernel->handle(Request::create('/api/v1/siswa/materi/'.$oralId, 'GET', [], [], [],
        ['HTTP_ACCEPT' => 'application/json', 'HTTP_AUTHORIZATION' => 'Bearer '.$token]));
    if ($response->getStatusCode() !== 200 || !(json_decode($response->getContent(), true)['data']['practice_available'] ?? false)) {
        throw new RuntimeException('Material detail hides available written practice.');
    }
    Auth::forgetGuards();
    $response = $kernel->handle(Request::create('/api/v1/siswa/latihan/mulai', 'POST',
        ['materi_id' => $oralId], [], [],
        ['HTTP_ACCEPT' => 'application/json', 'HTTP_AUTHORIZATION' => 'Bearer '.$token]));
    $session = json_decode($response->getContent(), true)['data'] ?? [];
    if ($response->getStatusCode() !== 201 || count($session['soal'] ?? []) !== 1
        || $session['soal'][0]['tipe'] !== 'multiple_choice') {
        throw new RuntimeException('Normal session without consent must include only written question.');
    }
    DB::table('students')->where('id', $student->id)->update(['parent_consent' => true]);
    Auth::forgetGuards();
    $response = $kernel->handle(Request::create('/api/v1/siswa/latihan/mulai', 'POST',
        ['materi_id' => $oralId, 'jenis_soal' => 'baca_lisan'], [], [],
        ['HTTP_ACCEPT' => 'application/json', 'HTTP_AUTHORIZATION' => 'Bearer '.$token]));
    $session = json_decode($response->getContent(), true)['data'] ?? [];
    if ($response->getStatusCode() !== 201 || count($session['soal'] ?? []) !== 1
        || $session['soal'][0]['tipe'] !== 'oral_reading') {
        throw new RuntimeException('Approved oral session did not include only oral question.');
    }
    echo "PASS practice availability requires teacher ownership and recording consent\n";
} finally {
    DB::rollBack();
    Auth::forgetGuards();
}
