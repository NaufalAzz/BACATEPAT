<?php

use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Storage;
use Illuminate\Support\Facades\Auth;
use Illuminate\Http\Request;
use Illuminate\Http\UploadedFile;
use App\Models\User;

require __DIR__.'/../vendor/autoload.php';
$app = require __DIR__.'/../bootstrap/app.php';
$kernel = $app->make(Illuminate\Contracts\Http\Kernel::class);
$kernel->bootstrap();
set_exception_handler(function (Throwable $error) { fwrite(STDERR, $error->getMessage().PHP_EOL); exit(1); });
if (getenv('BACATEPAT_INTEGRATION_TEST') !== '1' || !str_contains(DB::connection()->getDatabaseName(), '_qa_')) throw new RuntimeException('QA database required.');
config(['cache.default' => 'array', 'services.learning_ai.key' => null]);
Illuminate\Support\Facades\Http::preventStrayRequests();
$disk = Storage::fake('local');
DB::beginTransaction();
try {
    $user = User::where('username', 'demo.siswa.andi')->firstOrFail();
    $student = DB::table('students')->where('user_id', $user->id)->first();
    $teacher = User::findOrFail(DB::table('classes')->where('id', $student->current_class_id)->value('teacher_id'));
    $question = DB::table('questions')->where('teacher_id', $teacher->id)->where('question_type', 'oral_reading')->first();
    if (!$question) throw new RuntimeException('QA oral question required.');
    $attempt = (array) DB::table('practice_attempts')->where('student_id', $student->id)->first();
    unset($attempt['id']);
    $attempt['status'] = 'in_progress';
    $attempt['completion_token'] = null;
    $attempt['finished_at'] = null;
    $attempt['attempt_number'] = DB::table('practice_attempts')->max('attempt_number') + 1;
    $attemptId = DB::table('practice_attempts')->insertGetId($attempt);
    $answer = (array) DB::table('practice_attempt_answers')->first();
    unset($answer['id']);
    $answer['practice_attempt_id'] = $attemptId;
    $answer['question_id'] = $question->id;
    $answer['question_type'] = 'oral_reading';
    $answer['target_text_snapshot'] = $question->target_text;
    $answer['answered_at'] = null;
    DB::table('practice_attempt_answers')->insert($answer);
    DB::table('students')->where('id', $student->id)->update(['parent_consent' => true, 'ai_consent' => false]);
    $pcm = str_repeat(pack('v', 1000).pack('v', 64536), 8000);
    $wav = 'RIFF'.pack('V', 36 + strlen($pcm)).'WAVEfmt '.pack('VvvVVvv',16,1,1,8000,16000,2,16).'data'.pack('V',strlen($pcm)).$pcm;
    $disk->put('startup-fixture.wav', $wav);
    $token = $user->createToken('startup-upload-qa')->plainTextToken;
    $request = Request::create('/api/v1/siswa/rekaman', 'POST', ['soal_id' => $question->id, 'hasil_latihan_id' => $attemptId], [],
        ['file' => new UploadedFile($disk->path('startup-fixture.wav'), 'qa.wav', 'audio/wav', null, true)],
        ['HTTP_ACCEPT' => 'application/json', 'HTTP_AUTHORIZATION' => 'Bearer '.$token]);
    $response = $kernel->handle($request);
    if ($response->getStatusCode() !== 201) throw new RuntimeException('Upload failed: HTTP '.$response->getStatusCode());
    $recordId = json_decode($response->getContent(), true)['data']['rekaman_id'];
    $path = DB::table('voice_recordings')->where('id', $recordId)->value('private_storage_path');
    if (!$disk->exists($path)) throw new RuntimeException('Private upload not persisted.');
    echo "PASS real FFprobe upload and private storage\n";
    Auth::forgetGuards();
    $token = $teacher->createToken('startup-playback-qa')->plainTextToken;
    $response = $kernel->handle(Request::create('/api/v1/guru/rekaman/'.$recordId.'/audio', 'GET', [], [], [],
        ['HTTP_ACCEPT' => 'application/json', 'HTTP_AUTHORIZATION' => 'Bearer '.$token]));
    if ($response->getStatusCode() !== 200) throw new RuntimeException('Private playback failed: HTTP '.$response->getStatusCode());
    echo "PASS authorized private audio download\n";
} finally {
    DB::rollBack();
    if (isset($path)) $disk->delete($path);
    $disk->delete('startup-fixture.wav');
    Auth::forgetGuards();
}
