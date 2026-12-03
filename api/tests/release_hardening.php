<?php

use App\Models\User;
use App\Services\ProductionConfiguration;
use App\Services\RecordingRetention;
use Carbon\CarbonImmutable;
use Illuminate\Contracts\Http\Kernel;
use Illuminate\Support\Facades\Artisan;
use Illuminate\Support\Facades\Auth;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Mail;
use Illuminate\Support\Facades\Storage;

require __DIR__.'/../vendor/autoload.php';
$app = require __DIR__.'/../bootstrap/app.php';
$kernel = $app->make(Kernel::class);
$kernel->bootstrap();
$preparing = in_array('--prepare', $argv, true);
$qaDatabase = DB::connection()->getDatabaseName();
if (getenv('BACATEPAT_INTEGRATION_TEST') !== '1' || ($qaDatabase !== 'bacatepat_qa_readiness_20261203' && !($preparing && $qaDatabase === 'bacatepat_qa_20261203'))
    || (int) config('database.connections.mysql.port') !== 3308) throw new RuntimeException('Isolated readiness QA clone required.');
if ($preparing) {
    if (\Illuminate\Support\Facades\Schema::hasColumn('voice_recordings', 'retention_notified_at')
        && !\Illuminate\Support\Facades\Schema::hasColumn('voice_recordings', 'retention_notice_days')) {
        // Only refresh the unreleased QA schema when no notice has ever been issued.
        if (DB::table('voice_recordings')->whereNotNull('retention_notified_at')->orWhereNotNull('retention_notice_for')->exists()) {
            throw new RuntimeException('QA receipt data exists; refusing schema refresh.');
        }
        $path = 'database/migrations/2026_12_03_000002_add_recording_retention_notice.php';
        if (DB::table('migrations')->orderByDesc('batch')->orderByDesc('id')->value('migration') !== basename($path, '.php')) throw new RuntimeException('Notice migration is not last.');
        if (Artisan::call('migrate:rollback', ['--path' => $path, '--step' => 1, '--force' => true])) throw new RuntimeException('QA schema refresh failed.');
    }
    $exit = Artisan::call('migrate', ['--path' => 'database/migrations/2026_12_03_000002_add_recording_retention_notice.php', '--force' => true]);
    echo Artisan::output();
    exit($exit);
}
if (in_array('--migration-cycle', $argv, true)) {
    $snapshot = function () {
        return DB::table('voice_recordings')->orderBy('id')->get()->map(function ($row) {
            $row = (array) $row;
            unset($row['retention_notified_at'], $row['retention_notice_for'], $row['retention_notice_days']);
            ksort($row);
            return $row;
        })->all();
    };
    $before = $snapshot();
    $path = 'database/migrations/2026_12_03_000002_add_recording_retention_notice.php';
    if (DB::table('migrations')->orderByDesc('batch')->orderByDesc('id')->value('migration') !== basename($path, '.php')) throw new RuntimeException('Migration is not last.');
    if (Artisan::call('migrate:rollback', ['--path' => $path, '--step' => 1, '--force' => true])) throw new RuntimeException('Rollback failed.');
    if ($snapshot() !== $before) throw new RuntimeException('Recording data changed on rollback.');
    if (Artisan::call('migrate', ['--path' => $path, '--force' => true])) throw new RuntimeException('Reapply failed.');
    if ($snapshot() !== $before) throw new RuntimeException('Recording data changed on reapply.');
    echo json_encode(['PASS' => 2, 'FAIL' => 0, 'rollbackRecordingDataPreserved' => true, 'reapplyRecordingDataPreserved' => true]);
    exit(0);
}

$checks = [];
$check = function ($name, $value) use (&$checks) {
    $checks[] = ['name' => $name, 'status' => $value ? 'PASS' : 'FAIL'];
    if (!$value) throw new RuntimeException($name);
};
$rejected = function ($operation) {
    try { $operation(); return false; } catch (RuntimeException|InvalidArgumentException $error) { return true; }
};
$disk = Storage::fake('local');
$mailTransport = new \Illuminate\Mail\Transport\ArrayTransport;
$qaMailer = new \Illuminate\Mail\Mailer('qa-memory', app('view'), $mailTransport, app('events'));
$qaMailer->alwaysFrom('qa-only@example.invalid', 'QA retention');
Mail::swap($qaMailer);
CarbonImmutable::setTestNow(CarbonImmutable::parse('2026-12-03 12:00:00'));
DB::beginTransaction();
try {
    $service = app(RecordingRetention::class);
    $baseConfig = config('recordings');
    $pending = DB::table('voice_recordings as r')->leftJoin('audio_evaluations as e', 'e.recording_id', '=', 'r.id')
        ->whereNull('e.id')->where('r.status', 'uploaded')->firstOrFail(['r.*']);
    $evaluated = DB::table('audio_evaluations as e')->join('voice_recordings as r', 'r.id', '=', 'e.recording_id')
        ->firstOrFail(['r.id', 'e.id as evaluation_id', 'e.accuracy_score']);
    // All filesystem operations below use Storage::fake. Real QA/user recordings are never touched.
    DB::table('voice_recordings')->update(['private_storage_path' => null]);
    $row = DB::table('voice_recordings')->where('id', $pending->id);
    $path = 'recordings/hardening-pending.wav';
    $pcm = str_repeat(pack('v', 1000), 16000);
    $wav = 'RIFF'.pack('V', 36+strlen($pcm)).'WAVEfmt '.pack('VvvVVvv', 16, 1, 1, 16000, 32000, 2, 16).'data'.pack('V', strlen($pcm)).$pcm;
    $disk->put($path, $wav);
    $row->update(['private_storage_path' => $path, 'submitted_at' => '2026-11-01 12:00:00', 'delete_after' => null,
        'retention_notified_at' => null, 'retention_notice_for' => null]);
    $before = $row->first();
    $report = $service->run();
    $check('Unapproved default dry-run changes neither DB nor file', $disk->exists($path) && (array) $row->first() === (array) $before && $report['mode'] === 'dry-run');
    $check('Pending proposal is 30 days from submission', $report['records'][0]['expires_on'] === '2026-12-01');
    $check('Unapproved execute refused', $rejected(fn () => $service->run(true)));
    $check('Unapproved uploads do not commit proposed deadline', $service->pendingDeadline() === null);
    $check('Unapproved notifications refused', $rejected(fn () => $service->run(false, true)));
    config(['recordings.policy_approved' => true]);
    $check('Approved uploads get 30-day pending deadline', $service->pendingDeadline() === '2027-01-02');
    $check('Approved but deletion disabled refused', $rejected(fn () => $service->run(true)));
    config(['recordings.delete_enabled' => true]);
    $service->run(true);
    $check('Expired file cannot be deleted before notice', $disk->exists($path));
    config(['recordings.notify_enabled' => true, 'mail.default' => 'log']);
    $check('Log mail is not treated as delivery', $rejected(fn () => $service->run(false, true)));
    config(['mail.default' => 'smtp']);
    $owner = $service->query()->where('r.id', $pending->id)->firstOrFail();
    $attempt = DB::table($pending->diagnostic_attempt_id ? 'diagnostic_attempts' : 'practice_attempts')
        ->where('id', $pending->diagnostic_attempt_id ?? $pending->practice_attempt_id)->first();
    $teacherId = DB::table('classes')->where('id', $attempt->class_id)->value('teacher_id');
    DB::table('users')->where('id', $teacherId)->update(['email' => null]);
    $service->run(true, true);
    $check('Missing teacher email blocks notice and deletion', $row->value('retention_notified_at') === null && $disk->exists($path));
    DB::table('users')->where('id', $teacherId)->update(['email' => 'retention-qa@example.invalid']);
    $notice = $service->run(true, true);
    $check('Expiry email handed only to memory mail transport', $mailTransport->messages()->count() === 1);
    $check('Fake delivery records notice without deleting on same run', $notice['notified'] === 1 && $disk->exists($path));
    $service->run(false, true);
    $check('Repeated cleanup does not resend same notice', $mailTransport->messages()->count() === 1);
    $check('Notice deduplicated for same deadline', $row->value('retention_notice_for') === '2026-12-01');
    $service->run(true);
    $check('Seven-day notice grace respected for overdue legacy upload', $disk->exists($path));
    config(['recordings.notice_days' => 1]);
    CarbonImmutable::setTestNow(CarbonImmutable::parse('2026-12-05 12:00:00'));
    $service->run(true);
    $check('Reducing config cannot shorten seven days promised by sent notice', $disk->exists($path) && $row->value('retention_notice_days') === 7);
    $check('First notice freezes legacy deadline rather than later config drift', $row->value('delete_after') === '2026-12-01');
    config(['recordings.notice_days' => 7]);
    CarbonImmutable::setTestNow(CarbonImmutable::parse('2026-12-11 12:00:00'));
    $attemptBefore = (array) DB::table($pending->diagnostic_attempt_id ? 'diagnostic_attempts' : 'practice_attempts')->where('id', $attempt->id)->first();
    $service->run(true);
    $check('Approved expired pending file cleaned', !$disk->exists($path) && $row->value('private_storage_path') === null);
    $check('Pending attempt/progress history retained', $attemptBefore === (array) DB::table($pending->diagnostic_attempt_id ? 'diagnostic_attempts' : 'practice_attempts')->where('id', $attempt->id)->first());
    $check('Cleanup idempotent', $service->run(true)['deleted'] === 0);

    $reviewed = DB::table('voice_recordings')->where('id', $evaluated->id);
    $reviewedPath = 'recordings/hardening-reviewed.wav';
    $disk->put($reviewedPath, $wav);
    $reviewed->update(['private_storage_path' => $reviewedPath, 'status' => 'evaluated', 'delete_after' => '2026-12-10',
        'retention_notified_at' => '2026-12-01 12:00:00', 'retention_notice_for' => '2026-12-10', 'retention_notice_days' => 7]);
    $service->run(true);
    $check('Reviewed audio removed without changing evaluation/score', !$disk->exists($reviewedPath)
        && DB::table('audio_evaluations')->where('id', $evaluated->evaluation_id)->value('accuracy_score') === $evaluated->accuracy_score);
    $check('Teacher preference remains separate policy', $service->reviewedDeadline(90) === '2027-03-11');
    config(['recordings.reviewed_mode' => 'fixed', 'recordings.reviewed_days' => 45]);
    $check('Fixed reviewed environment override supported', $service->reviewedDeadline(90) === '2027-01-25');

    $disk->put($path, $wav);
    $row->update(['private_storage_path' => $path, 'delete_after' => '2026-12-20',
        'retention_notified_at' => '2026-11-01 12:00:00', 'retention_notice_for' => '2026-12-20']);
    $service->run(true);
    $check('Approved execute never deletes before expiry even with old notice', $disk->exists($path));
    $row->update(['delete_after' => '2026-12-17', 'retention_notified_at' => null, 'retention_notice_for' => null]);
    $service->run(false, true);
    $check('Pre-expiry warning delivered within seven-day window', $row->value('retention_notice_for') === '2026-12-17' && $disk->exists($path));

    $disk->put($path, $wav);
    $row->update(['private_storage_path' => $path, 'delete_after' => '2026-12-09',
        'retention_notified_at' => '2026-11-01 12:00:00', 'retention_notice_for' => '2026-12-01']);
    $service->run(true);
    $check('Changed deadline requires a new notice', $disk->exists($path));
    $failingMail = new class extends RecordingRetention {
        protected function sendNotice(string $email, int $id, string $expiry, int $noticeDays): void { throw new RuntimeException('QA mail transport failure'); }
    };
    $check('Delivery failure aborts without recording success', $rejected(fn () => $failingMail->run(false, true)) && $row->value('retention_notice_for') === '2026-12-01');
    $row->update(['retention_notice_for' => '2026-12-09']);
    $disk->delete($path);
    $service->run(true);
    $check('Already missing expired file finalized safely', $row->value('private_storage_path') === null);
    $disk->put('outside.wav', $wav);
    $row->update(['private_storage_path' => 'recordings/../outside.wav']);
    $check('Path traversal deletion refused', $rejected(fn () => $service->run(true)) && $disk->exists('outside.wav'));
    $row->update(['private_storage_path' => null]);
    config(['recordings.pending_days' => 0]);
    $check('Invalid retention duration refused', $rejected(fn () => $service->run()));
    config(['recordings' => $baseConfig]);
    $check('Dry-run plus execute rejected by CLI', Artisan::call('rekaman:retensi', ['--dry-run' => true, '--execute' => true]) === 1);
    $check('Default CLI is safe preview', Artisan::call('rekaman:retensi') === 0 && json_decode(trim(Artisan::output()), true)['mode'] === 'dry-run');
    $check('CLI execute default disabled', Artisan::call('rekaman:retensi', ['--execute' => true]) === 1);
    $schedule = app(\Illuminate\Console\Scheduling\Schedule::class)->events();
    $retentionEvents = array_values(array_filter($schedule, fn ($event) => str_contains($event->command ?? '', 'rekaman:retensi')));
    $check('Default scheduled task is non-destructive', count($retentionEvents) === 1 && !str_contains($retentionEvents[0]->command, '--execute') && $retentionEvents[0]->withoutOverlapping);

    $production = app(ProductionConfiguration::class);
    $check('Current QA configuration rejected for production', count($production->issues()) > 0);
    // Reserved .invalid URLs and in-memory values are unit fixtures, never deployed credentials or domains.
    config(['app.debug' => false, 'app.url' => 'https://release-fixture.invalid', 'app.key' => 'base64:'.base64_encode(str_repeat('q', 32)),
        'database.connections.mysql.username' => 'qa_fixture_only', 'database.connections.mysql.password' => 'not-a-real-credential',
        'cors.allowed_origins' => ['https://release-fixture.invalid']]);
    $check('Structurally complete configuration passes offline checks only', $production->issues() === []);
    foreach (['http://release-fixture.invalid', 'https://localhost', 'https://127.0.0.1', 'https://user:pass@release-fixture.invalid', 'https://release-fixture.invalid?secret=x'] as $url) {
        config(['app.url' => $url]);
        $check('Unsafe production URL rejected: '.parse_url($url, PHP_URL_SCHEME).'/'.(parse_url($url, PHP_URL_HOST) ?: 'invalid'), count($production->issues()) > 0);
    }
    config(['app.url' => 'https://release-fixture.invalid', 'cors.allowed_origins' => ['*']]);
    $check('Wildcard CORS rejected', count($production->issues()) > 0);
    config(['cors.allowed_origins' => ['https://release-fixture.invalid'], 'app.debug' => true]);
    $check('Production debug enabled rejected', count($production->issues()) > 0);
    config(['app.debug' => false, 'recordings.delete_enabled' => true]);
    $check('Unapproved retention activation rejected', count($production->issues()) > 0);
    config(['recordings' => $baseConfig]);

    $teacher = User::findOrFail($teacherId);
    $teacherToken = $teacher->createToken('qa-retention')->plainTextToken;
    $student = User::findOrFail(DB::table('students')->where('id', $pending->student_id)->value('user_id'));
    $studentToken = $student->createToken('qa-retention')->plainTextToken;
    $lastAudioResponse = null;
    $http = function ($token = null) use ($kernel, $pending, &$lastAudioResponse) {
        Auth::forgetGuards();
        $req = \Illuminate\Http\Request::create('/api/v1/guru/rekaman/'.$pending->id.'/audio', 'GET', [], [], [],
            ['HTTP_ACCEPT' => 'application/json'] + ($token ? ['HTTP_AUTHORIZATION' => 'Bearer '.$token] : []));
        $lastAudioResponse = $kernel->handle($req);
        return $lastAudioResponse->getStatusCode();
    };
    $check('Unauthenticated audio access denied', $http() === 401);
    $check('Student cannot use teacher audio endpoint', $http($studentToken) === 403);
    $disk->put($path, $wav);
    $row->update(['private_storage_path' => $path]);
    DB::table('students')->where('id', $pending->student_id)->update(['parent_consent' => true]);
    $check('Owner teacher can stream private QA WAV', $http($teacherToken) === 200);
    $check('Authenticated recording response is private and no-store', $lastAudioResponse->headers->hasCacheControlDirective('private')
        && $lastAudioResponse->headers->hasCacheControlDirective('no-store') && !$lastAudioResponse->headers->hasCacheControlDirective('public'));
    DB::table('students')->where('id', $pending->student_id)->update(['parent_consent' => false]);
    $check('Revoked consent blocks private stream', $http($teacherToken) === 404);
    $other = User::where('role', 'guru')->where('id', '!=', $teacherId)->first();
    if (!$other) {
        $other = User::findOrFail(DB::table('users')->insertGetId(['username' => 'qa.retention.'.bin2hex(random_bytes(4)),
            'name' => 'Other teacher QA', 'role' => 'guru', 'password_hash' => $teacher->password_hash]));
    }
    $check('Other teacher cannot stream private recording', $http($other->createToken('qa-retention')->plainTextToken) === 404);
    Auth::forgetGuards();
    $unsigned = $kernel->handle(\Illuminate\Http\Request::create('/storage/recordings/hardening-pending.wav', 'GET', [], [], [], ['HTTP_ACCEPT' => 'application/json']));
    $check('Unsigned public-storage URL cannot expose private file', in_array($unsigned->getStatusCode(), [403, 404], true));

    $kind = $pending->diagnostic_attempt_id ? 'diagnostic' : 'practice';
    $attemptId = $pending->diagnostic_attempt_id ?? $pending->practice_attempt_id;
    DB::table($kind.'_attempts')->where('id', $attemptId)->update(['status' => 'in_progress']);
    DB::table($kind.'_attempt_answers')->where($kind.'_attempt_id', $attemptId)->where('question_id', $pending->question_id)
        ->update(['answered_at' => null, 'score' => null]);
    DB::table('students')->where('id', $pending->student_id)->update(['parent_consent' => true, 'ai_consent' => false]);
    config(['recordings.policy_approved' => true, 'recordings.delete_enabled' => true,
        'recordings.reviewed_mode' => 'fixed', 'recordings.reviewed_days' => 45]);
    $disk->put('upload-source.wav', $wav);
    Auth::forgetGuards();
    $upload = new \Illuminate\Http\UploadedFile($disk->path('upload-source.wav'), 'retention.wav', 'audio/wav', null, true);
    $req = \Illuminate\Http\Request::create('/api/v1/siswa/rekaman', 'POST', [
        'soal_id' => $pending->question_id, ($kind === 'diagnostic' ? 'hasil_diagnostik_id' : 'hasil_latihan_id') => $attemptId,
    ], [], ['file' => $upload], ['HTTP_ACCEPT' => 'application/json', 'HTTP_AUTHORIZATION' => 'Bearer '.$studentToken]);
    DB::table('students')->where('id', $pending->student_id)->update(['parent_consent' => false]);
    $response = $kernel->handle(clone $req);
    $check('Upload without current guardian consent denied', $response->getStatusCode() === 403);
    DB::table('students')->where('id', $pending->student_id)->update(['parent_consent' => true]);
    Auth::forgetGuards();
    $response = $kernel->handle($req);
    $check('Real upload endpoint accepts FFprobe-validated QA WAV', $response->getStatusCode() === 201);
    $newId = json_decode($response->getContent(), true)['data']['rekaman_id'];
    $newRecording = DB::table('voice_recordings')->where('id', $newId)->first();
    $check('Upload persists approved pending deadline and private file', $newRecording->delete_after === $service->pendingDeadline() && $disk->exists($newRecording->private_storage_path));
    DB::table('voice_recordings')->where('id', $newId)->update(['retention_notified_at' => now(), 'retention_notice_for' => $newRecording->delete_after]);
    Auth::forgetGuards();
    $req = \Illuminate\Http\Request::create('/api/v1/guru/rekaman/'.$newId.'/evaluasi', 'POST', [
        'nilai_ketepatan' => 85, 'nilai_kelancaran' => 80, 'komentar' => 'QA retention test only', 'saran' => 'QA fixture',
    ], [], [], ['HTTP_ACCEPT' => 'application/json', 'HTTP_AUTHORIZATION' => 'Bearer '.$teacherToken]);
    $response = $kernel->handle($req);
    $check('Real teacher endpoint persists evaluation', $response->getStatusCode() === 201);
    $reviewedData = DB::table('voice_recordings')->where('id', $newId)->first();
    $check('Evaluation changes deadline and invalidates pending notice', $reviewedData->delete_after === $service->reviewedDeadline(90)
        && $reviewedData->retention_notified_at === null && $reviewedData->retention_notice_for === null);
    DB::table('voice_recordings')->where('id', $newId)->update(['delete_after' => '2026-12-01',
        'retention_notified_at' => '2026-11-01 12:00:00', 'retention_notice_for' => '2026-12-01', 'retention_notice_days' => 7]);
    $service->run(true);
    $check('Evaluated upload file cleaned without removing actual grade', !$disk->exists($newRecording->private_storage_path)
        && (float) DB::table('audio_evaluations')->where('recording_id', $newId)->value('accuracy_score') === 85.0);
    Auth::forgetGuards();
    $req = \Illuminate\Http\Request::create('/api/v1/siswa/evaluasi', 'GET', [], [], [],
        ['HTTP_ACCEPT' => 'application/json', 'HTTP_AUTHORIZATION' => 'Bearer '.$studentToken]);
    $response = $kernel->handle($req);
    $results = json_decode($response->getContent(), true)['data'] ?? [];
    $check('Student results remain readable after recording file expiry', $response->getStatusCode() === 200
        && collect($results)->contains(fn ($item) => $item['comment'] === 'QA retention test only' && (float) $item['accuracy_score'] === 85.0));
    Auth::forgetGuards();
    $req = \Illuminate\Http\Request::create('/api/v1/auth/learning-data', 'GET', [], [], [],
        ['HTTP_ACCEPT' => 'application/json', 'HTTP_AUTHORIZATION' => 'Bearer '.$studentToken]);
    $response = $kernel->handle($req);
    $learning = json_decode($response->getContent(), true)['data']['recordings'] ?? [];
    $check('Mobile learning DTO retains evaluated grade after file deletion', $response->getStatusCode() === 200
        && collect($learning)->contains(fn ($item) => $item['id'] === $newId && $item['status'] === 'file_deleted' && (float) $item['accuracy_score'] === 85.0));
    echo json_encode(['totals' => ['PASS' => count($checks), 'FAIL' => 0], 'checks' => $checks,
        'files' => 'Storage::fake only; valid PCM WAV fixture', 'mail' => 'ArrayTransport in memory only; no messages delivered', 'databaseRolledBack' => true], JSON_PRETTY_PRINT)."\n";
} catch (Throwable $error) {
    $failed = true;
    echo json_encode(['totals' => ['PASS' => count(array_filter($checks, fn ($c) => $c['status'] === 'PASS')), 'FAIL' => 1],
        'checks' => $checks, 'error' => $error->getMessage()], JSON_PRETTY_PRINT)."\n";
} finally {
    DB::rollBack();
    $cleanupPaths = ['recordings/hardening-pending.wav', 'recordings/hardening-reviewed.wav', 'outside.wav', 'upload-source.wav'];
    if (isset($newRecording)) $cleanupPaths[] = $newRecording->private_storage_path;
    $disk->delete($cleanupPaths);
    CarbonImmutable::setTestNow();
    Auth::forgetGuards();
}
if (isset($failed)) exit(1);
