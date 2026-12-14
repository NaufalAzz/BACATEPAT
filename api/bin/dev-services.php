<?php

use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;
use Symfony\Component\Console\Input\ArrayInput;
use Symfony\Component\Process\Process;

require __DIR__.'/../vendor/autoload.php';
$app = require __DIR__.'/../bootstrap/app.php';
$kernel = $app->make(Illuminate\Contracts\Console\Kernel::class);
try {
    $kernel->bootstrap();
    $mode = $argv[1] ?? 'check';
    if ($app->configurationIsCached()) throw new DomainException('Jalankan php artisan config:clear dari folder api terlebih dahulu.');
    if (!in_array(config('app.env'), ['local', 'testing', 'development'])) throw new DomainException('Startup ini hanya untuk development atau QA.');
    if ($mode === 'check') {
        if (!config('app.key')) throw new DomainException('APP_KEY belum tersedia.');
        try { DB::select('SELECT 1'); } catch (Throwable $error) {
            $driverCode = (int) ($error->errorInfo[1] ?? 0);
            $message = match ($driverCode) {
                2002, 2003 => 'MySQL tidak dapat dihubungi. Aktifkan MySQL di Laragon dan pastikan port DB_PORT sesuai; database QA tidak menggantikan database aplikasi.',
                1045 => 'Login MySQL ditolak. Periksa DB_USERNAME dan DB_PASSWORD pada api/.env.',
                1049 => 'Database yang dikonfigurasi belum tersedia. Periksa DB_DATABASE pada api/.env; startup tidak membuat atau mereset database.',
                default => 'Koneksi database gagal. Periksa layanan MySQL dan konfigurasi api/.env.',
            };
            throw new DomainException($message);
        }
        $cacheKey = 'startup-probe-'.bin2hex(random_bytes(12));
        try {
            Illuminate\Support\Facades\Cache::put($cacheKey, 'ready', 30);
            if (Illuminate\Support\Facades\Cache::get($cacheKey) !== 'ready') throw new DomainException();
            Illuminate\Support\Facades\Cache::forget($cacheKey);
        } catch (Throwable) { throw new DomainException('Cache Laravel tidak siap. Periksa CACHE_STORE dan izin storage; migrasi tidak dijalankan otomatis.'); }
        foreach (['users', 'materials', 'questions', 'jobs', 'learning_audio', 'learning_audio_quota'] as $table) {
            if (!Schema::hasTable($table)) throw new DomainException('Schema belum lengkap. Tinjau dan jalankan migrasi secara manual pada database yang dimaksud.');
        }
        $queueConnection = config('queue.connections.learning_audio.connection');
        if ($queueConnection && $queueConnection !== config('database.default')) throw new DomainException('Learning audio queue wajib menggunakan koneksi database backend yang sama.');
        $quota = DB::table('learning_audio_quota')->where('id', 1)->first();
        if (!$quota) throw new DomainException('Catatan kuota tidak tersedia; startup tidak akan mengatur ulang kuota.');
        $ffmpeg = config('learning_audio.ffmpeg');
        if ($ffmpeg === 'ffmpeg' && is_file(base_path('../tools/ffmpeg/bin/ffmpeg.exe'))) $ffmpeg = base_path('../tools/ffmpeg/bin/ffmpeg.exe');
        if (str_contains(str_replace('\\', '/', $ffmpeg), 'audio-soal-preview/')) throw new DomainException('Pindahkan konfigurasi GEMINI_TTS_FFMPEG ke instalasi stabil atau PATH.');
        try {
            $probe = new Process([$ffmpeg, '-hide_banner', '-encoders']);
            $probe->setTimeout(10)->run();
            if (!$probe->isSuccessful() || !str_contains($probe->getOutput(), 'libmp3lame')) throw new DomainException();
        } catch (Throwable) { throw new DomainException('FFmpeg dengan encoder libmp3lame belum siap. Atur GEMINI_TTS_FFMPEG atau gunakan -Ffmpeg.'); }
        $ffprobe = (new Symfony\Component\Process\ExecutableFinder)->find('ffprobe', null,
            [dirname($ffmpeg), base_path('../tools/ffmpeg/bin')]);
        if (!$ffprobe) throw new DomainException('FFprobe belum tersedia untuk upload rekaman. Pasang ffprobe pada PATH atau tools/ffmpeg/bin.');
        $probe = new Process([$ffprobe, '-version']);
        $probe->setTimeout(10)->run();
        if (!$probe->isSuccessful()) throw new DomainException('FFprobe tidak dapat dijalankan untuk memvalidasi rekaman.');
        $forceHold = getenv('BACATEPAT_FORCE_HOLD') === '1';
        $generationReady = (bool) config('learning_audio.enabled') && (bool) (config('learning_audio.supertonic_python') || config('learning_audio.key'));
        $approved = !$forceHold && $generationReady;
        $studioReady = !$forceHold && \App\Services\StudioDraft::providerReady();
        echo json_encode(['ok' => true, 'ffmpeg' => $ffmpeg, 'ffprobe' => $ffprobe, 'origins' => config('cors.allowed_origins', []), 'generation' => $approved ? 'ENABLED' : 'HOLD', 'studio' => $studioReady ? 'ENABLED' : 'HOLD',
            'quota_day' => $quota->day, 'quota_used' => $quota->requests, 'blocked_until' => $quota->blocked_until,
            'reset_at' => App\Services\LearningNarration::nextDay()->toIso8601String()], JSON_THROW_ON_ERROR);
        exit(0);
    }
    if ($mode === 'worker') {
        if (getenv('BACATEPAT_FORCE_HOLD') === '1' || !config('learning_audio.enabled') || !(config('learning_audio.supertonic_python') || config('learning_audio.key'))) {
            echo "Learning audio worker HOLD: antrean tidak diambil sebelum persetujuan generasi.\n";
            while (true) sleep(30);
        }
        exit($kernel->handle(new ArrayInput(['command' => 'queue:work', 'connection' => 'learning_audio',
            '--queue' => 'learning-audio', '--timeout' => 210, '--tries' => 0, '--sleep' => 3])));
    }
    throw new DomainException('Mode startup tidak dikenal.');
} catch (Throwable $error) {
    $message = $error instanceof DomainException && $error->getPrevious() === null && !str_contains($error->getMessage(), 'SQLSTATE')
        ? $error->getMessage() : 'Pemeriksaan startup gagal. Periksa dependency dan konfigurasi backend.';
    fwrite(STDERR, $message.PHP_EOL);
    exit(1);
}
