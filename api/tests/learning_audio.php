<?php

use App\Http\Controllers\ContentController;
use App\Http\Controllers\LearningAudioController;
use App\Jobs\GenerateLearningAudio;
use App\Models\User;
use App\Services\GeminiNarrator;
use App\Services\LearningNarration;
use Carbon\CarbonImmutable;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Artisan;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Storage;

require __DIR__.'/../vendor/autoload.php';
$app = require __DIR__.'/../bootstrap/app.php';
$app->make(Illuminate\Contracts\Console\Kernel::class)->bootstrap();
if (getenv('BACATEPAT_INTEGRATION_TEST') !== '1') throw new RuntimeException('QA opt-in required.');
config(['database.connections.mysql.host' => '127.0.0.1', 'database.connections.mysql.port' => 3308,
    'database.connections.mysql.database' => 'bacatepat_qa_gemini_20261205', 'database.connections.mysql.username' => 'root', 'database.connections.mysql.password' => '',
    'learning_audio.enabled' => true, 'learning_audio.key' => 'mock-key-not-real', 'learning_audio.supertonic_python' => null,
    'learning_audio.ffmpeg' => getenv('TEST_FFMPEG') ?: 'ffmpeg']);
$pdo = new PDO('mysql:host=127.0.0.1;port=3308', 'root', '');
$pdo->exec('CREATE DATABASE IF NOT EXISTS bacatepat_qa_gemini_20261205 CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci');
DB::purge();
Http::preventStrayRequests();
Artisan::call('migrate', ['--force' => true]);
if (!DB::table('users')->exists()) Artisan::call('db:seed', ['--force' => true]);
$passed = 0;
set_exception_handler(function (Throwable $e) { fwrite(STDERR, $e->getMessage().PHP_EOL); exit(1); });
function check(bool $value, string $name): void { global $passed; if (!$value) throw new RuntimeException('FAIL: '.$name); $passed++; echo "PASS: $name\n"; }
$sourceWav = file_get_contents(base_path('../audio-soal-preview/gemini/achernar/02-soal.wav'));
$service = app(LearningNarration::class);
$provider = new GeminiNarrator;
$run = function (string $hash) use ($service, $provider) {
    $job = (new GenerateLearningAudio($hash))->withFakeQueueInteractions();
    $job->handle($service, $provider);
    return $job;
};
Storage::fake('local');
$queueHash = LearningNarration::hash('QA persistent queue check');
try {
    $service->ensure('QA persistent queue check');
    $service->ensure('QA persistent queue check');
    check(DB::table('jobs')->where('queue', 'learning-audio')->where('payload', 'like', '%'.$queueHash.'%')->count() === 1, 'persistent queue contains one deduplicated job');
} finally {
    DB::table('jobs')->where('queue', 'learning-audio')->where('payload', 'like', '%'.$queueHash.'%')->delete();
    DB::table('learning_audio')->where('hash', $queueHash)->delete();
}
DB::beginTransaction();
try {
    CarbonImmutable::setTestNow('2026-12-05 13:00:00 UTC');
    check($service->reserve('Test') !== null, 'preview quota exhausted before reset');
    CarbonImmutable::setTestNow('2026-12-06 09:00:00 UTC');
    check($service->reserve('Test') === null, 'Pacific daily reset');
    check($service->reserve('Test') === null && $service->reserve('Test') === null && $service->reserve('Test') !== null, '3 RPM persistent limiter');
    DB::table('learning_audio_quota')->update(['requests' => 0, 'recent' => '[]']);
    check($service->reserve(str_repeat('a', 6000)) === null && $service->reserve(str_repeat('b', 6000)) !== null, '10000 TPM conservative budget');
    DB::table('learning_audio_quota')->update(['requests' => 0, 'recent' => '[]']);
    $long = str_repeat('Baca dengan tenang. ', 1600);
    check(implode('', LearningNarration::segments($long)) === $long && max(array_map('strlen', LearningNarration::segments($long))) <= 6000, 'long text segmentation preserves every character');
    $teacher = User::where('username', 'demo.guru.rina')->firstOrFail();
    $student = User::where('username', 'demo.siswa.andi')->firstOrFail();
    $request = Request::create('/', 'POST', ['judul' => 'Audio QA', 'aspek' => 'kalimat', 'tingkat_kesulitan' => 1, 'konten' => 'Baca buku bersama ibu.', 'status' => 'aktif']);
    $request->setUserResolver(fn () => $teacher);
    $response = app(ContentController::class)->material($request);
    $id = $response->getData(true)['data']['id'];
    $hash = LearningNarration::hash('Baca buku bersama ibu.');
    check(DB::table('learning_audio')->where('hash', $hash)->exists(), 'material save schedules audio');
    $service->sync('material', $id);
    check(DB::table('learning_audio')->where('hash', $hash)->count() === 1, 'identical text deduplication');
    Http::fake(['generativelanguage.googleapis.com/*' => Http::response(['steps' => [['content' => [['type' => 'audio', 'data' => base64_encode($sourceWav)]]]]])]);
    $run($hash);
    check($service->status('Baca buku bersama ibu.')['status'] === 'ready', 'mock generation and real FFmpeg MP3 encoding');
    check($service->status('Baca buku bersama ibu.')['provider'] === null, 'provider metadata does not mislabel non-Supertonic audio');
    $captured = Http::recorded()[0][0]->data();
    check($captured['model'] === GeminiNarrator::MODEL && $captured['generation_config']['speech_config'][0]['voice'] === 'Achernar' && $captured['input'][0]['content'][0]['annotations'][0]['style'] === GeminiNarrator::STYLE, 'Original model voice style');
    $run($hash);
    check(Http::recorded()->count() === 1, 'ready audio reused without API request');
    $request->merge(['konten' => 'Baca kalimat baru.']);
    app(ContentController::class)->material($request, $id);
    check($service->status('Baca kalimat baru.')['status'] === 'pending', 'text edit schedules separate revision');
    $run($hash);
    check($service->status('Baca kalimat baru.')['status'] === 'pending', 'old job cannot overwrite new revision');
    $locked = $service->ensure('Audio terkunci.');
    DB::table('learning_audio')->where('hash', $locked->hash)->update(['lease' => 'other-worker', 'lease_until' => now()->addMinutes(5)]);
    $run($locked->hash);
    check(Http::recorded()->count() === 1, 'active lease prevents double generation');
    $pending = $service->ensure('Kuota habis.');
    DB::table('learning_audio_quota')->update(['requests' => 10]);
    $job = $run($pending->hash);
    check($job->job->isReleased() && $service->status('Kuota habis.')['status'] === 'pending' && Http::recorded()->count() === 1, 'quota full releases job without provider request');
    DB::table('learning_audio_quota')->update(['requests' => 0, 'recent' => '[]']);
    Http::swap(new Illuminate\Http\Client\Factory); Http::preventStrayRequests();
    Http::fake(['generativelanguage.googleapis.com/*' => Http::response(['error' => ['message' => 'mock limit']], 429)]);
    $rate = $service->ensure('Batas server.'); $job = $run($rate->hash);
    check($job->job->isReleased() && DB::table('learning_audio_quota')->value('blocked_until') !== null, '429 persistent cooldown no immediate retry');
    DB::table('learning_audio_quota')->update(['requests' => 0, 'recent' => '[]', 'blocked_until' => null]);
    Http::swap(new Illuminate\Http\Client\Factory); Http::preventStrayRequests();
    Http::fake(['generativelanguage.googleapis.com/*' => Http::response(['error' => ['message' => 'mock-key-not-real']], 500)]);
    $bad = $service->ensure('Kegagalan aman.'); $run($bad->hash);
    check($service->status('Kegagalan aman.')['error_code'] === 'generation_failed', 'provider failure sanitized and not retried');
    $qRequest = Request::create('/', 'POST', ['aspek' => 'kalimat', 'tingkat_kesulitan' => 1, 'tipe' => 'pilihan_ganda', 'penggunaan' => 'latihan', 'pertanyaan' => 'Pilih kalimat.', 'stimulus' => 'Kegiatan membaca buku.', 'opsi_jawaban' => ['Rahasia jawaban', 'Pilihan lain'], 'kunci_jawaban' => 'Rahasia jawaban', 'umpan_balik' => 'Penjelasan rahasia', 'materi_id' => $id]);
    $qRequest->setUserResolver(fn () => $teacher);
    $saved = app(ContentController::class)->question($qRequest)->getData(true)['data']['id'];
    check($service->status('Pilih kalimat.')['status'] === 'pending' && $service->status('Kegiatan membaca buku.')['status'] === 'pending', 'question instruction and stimulus scheduled separately');
    check(!DB::table('learning_audio')->whereIn('text', ['Rahasia jawaban', 'Penjelasan rahasia'])->exists(), 'answer key and explanation excluded');
    $controller = app(LearningAudioController::class);
    $read = Request::create('/', 'GET'); $read->setUserResolver(fn () => $student);
    check($controller->show($read, 'material', $id, 'content', $service)['data']['status'] === 'pending', 'authorized student and shared state');
    $read->setUserResolver(fn () => $teacher);
    check($controller->show($read, 'material', $id, 'content', $service)['data']['status'] === 'pending', 'teacher sees shared audio state');
    $animationCaption = 'Baca kata bola.';
    $animationHash = LearningNarration::supertonicHash($animationCaption);
    $animationBlocks = [['jenis' => 'animation', 'animation_type' => 'kata', 'steps' => [[
        'caption' => $animationCaption, 'parts' => ['bo', 'la'], 'focus' => 0,
        'audio_ref' => ['provider' => 'supertonic-3', 'hash' => $animationHash],
    ]]]];
    DB::table('materials')->where('id', $id)->update(['content_blocks' => json_encode($animationBlocks, JSON_UNESCAPED_UNICODE)]);
    DB::table('learning_audio')->insert(['hash' => $animationHash, 'text' => $animationCaption, 'status' => 'ready', 'created_at' => now(), 'updated_at' => now()]);
    Storage::disk('local')->put('learning-audio/'.$animationHash.'/audio.mp3', 'qa-mp3-bytes');
    check($service->status($animationCaption)['provider'] === 'supertonic-3', 'ready Supertonic audio reports disclosure provider metadata');
    $read->setUserResolver(fn () => $student);
    $read->query->set('ref', $animationHash);
    check($controller->show($read, 'material', $id, 'animation', $service)['data'] === ['status' => 'ready', 'version' => $animationHash], 'reviewed animation reference resolves only its exact caption and provider hash');
    $read->query->set('file', '1'); $read->query->set('version', $animationHash);
    check($controller->show($read, 'material', $id, 'animation', $service)->getStatusCode() === 200, 'authorized animation MP3 served from private storage');
    $read->query->remove('file'); $read->query->remove('version'); $read->query->set('ref', str_repeat('a', 64));
    try { $controller->show($read, 'material', $id, 'animation', $service); check(false, 'unattached animation ref denied'); } catch (Symfony\Component\HttpKernel\Exception\HttpException $e) { check($e->getStatusCode() === 404, 'unattached animation ref denied'); }
    $read->query->set('ref', $animationHash);
    $other = new User; $other->forceFill(['id' => 999999, 'role' => 'guru', 'status' => 'aktif']);
    $read->setUserResolver(fn () => $other);
    try { $controller->show($read, 'material', $id, 'content', $service); check(false, 'cross teacher access'); } catch (Illuminate\Database\RecordNotFoundException) { check(true, 'cross teacher denied'); }
    $read->setUserResolver(fn () => $student);
    $read->query->set('file', '1'); $read->query->set('version', $hash);
    try { $controller->show($read, 'material', $id, 'content', $service); check(false, 'stale playback'); } catch (Symfony\Component\HttpKernel\Exception\HttpException $e) { check($e->getStatusCode() === 409, 'stale/pending playback rejected'); }
    $read->query->remove('file');
    try { $controller->show($read, 'question', $saved, 'question', $service); check(false, 'draft audio'); } catch (Illuminate\Database\RecordNotFoundException) { check(true, 'draft question hidden from student'); }
    $snapshot = DB::table('practice_attempt_answers as a')->join('practice_attempts as t', 't.id', '=', 'a.practice_attempt_id')->join('students as s', 's.id', '=', 't.student_id')->where('s.user_id', $student->id)->first(['a.*']);
    $read->query->set('attempt', $snapshot->practice_attempt_id);
    check(isset($controller->show($read, 'practice', $snapshot->question_id, 'instruction', $service)['data']['status']), 'attempt snapshot audio authorization');
    $read->query->set('attempt', 999999);
    try { $controller->show($read, 'practice', $snapshot->question_id, 'instruction', $service); check(false, 'attempt denied'); } catch (Symfony\Component\HttpKernel\Exception\HttpException $e) { check($e->getStatusCode() === 404, 'foreign/missing attempt denied'); }
    DB::table('learning_audio')->where('hash', $hash)->update(['updated_at' => now()->subDays(8)]);
    Artisan::call('learning-audio:cleanup');
    check(Storage::disk('local')->exists('learning-audio/'.$hash.'/audio.mp3'), 'cleanup dry-run preserves unused audio');
    Artisan::call('learning-audio:cleanup', ['--execute' => true]);
    check(!Storage::disk('local')->exists('learning-audio/'.$hash.'/audio.mp3') && !DB::table('learning_audio')->where('hash', $hash)->exists(), 'cleanup removes only unreferenced old audio');
    $protectedHash = LearningNarration::hash('Baca kalimat baru.');
    DB::table('learning_audio')->where('hash', $protectedHash)->update(['status' => 'ready', 'updated_at' => now()->subDays(8)]);
    Artisan::call('learning-audio:cleanup', ['--execute' => true]);
    check(DB::table('learning_audio')->where('hash', $protectedHash)->exists(), 'cleanup protects current material revision');
    DB::table('learning_audio')->where('hash', $animationHash)->update(['updated_at' => now()->subDays(8)]);
    Artisan::call('learning-audio:cleanup', ['--execute' => true]);
    check(DB::table('learning_audio')->where('hash', $animationHash)->exists() && Storage::disk('local')->exists('learning-audio/'.$animationHash.'/audio.mp3'), 'cleanup preserves approved animation audio references and private media');
    echo "$passed checks PASS; all provider requests mocked.\n";
} finally {
    DB::rollBack(); CarbonImmutable::setTestNow();
}
