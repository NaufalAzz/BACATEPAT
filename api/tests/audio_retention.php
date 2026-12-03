<?php

use Illuminate\Contracts\Console\Kernel;
use Illuminate\Support\Facades\Artisan;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Storage;

require __DIR__.'/../vendor/autoload.php';
$app = require __DIR__.'/../bootstrap/app.php';
$app->make(Kernel::class)->bootstrap();
if (getenv('BACATEPAT_INTEGRATION_TEST') !== '1' || !str_contains(DB::connection()->getDatabaseName(), '_qa_')) {
    throw new RuntimeException('Use the disposable integration database.');
}
$disk = Storage::fake('local');
DB::beginTransaction();
try {
    $audio = DB::table('audio_evaluations as e')->join('voice_recordings as r', 'r.id', '=', 'e.recording_id')
        ->firstOrFail(['r.id', 'e.id as evaluation_id', 'e.accuracy_score']);
    $path = 'recordings/retention-test.wav';
    $disk->put($path, 'synthetic');
    $row = DB::table('voice_recordings')->where('id', $audio->id);
    $row->update(['private_storage_path' => $path, 'delete_after' => today()->addDay(), 'status' => 'evaluated',
        'retention_notified_at' => now()->subDays(8), 'retention_notice_for' => today()->addDay(), 'retention_notice_days' => 7]);
    Artisan::call('rekaman:retensi');
    if (! $disk->exists($path)) {
        throw new RuntimeException('Premature deletion.');
    }
    $row->update(['delete_after' => today(), 'retention_notice_for' => today()]);
    config(['recordings.policy_approved' => true, 'recordings.delete_enabled' => true]);
    Artisan::call('rekaman:retensi', ['--execute' => true]);
    Artisan::call('rekaman:retensi', ['--execute' => true]);
    $score = DB::table('audio_evaluations')->where('id', $audio->evaluation_id)->value('accuracy_score');
    if ($disk->exists($path) || $row->value('private_storage_path') !== null || $score !== $audio->accuracy_score) {
        throw new RuntimeException('Retention or score preservation failed.');
    }
    echo "Audio retention passed.\n";
} finally {
    DB::rollBack();
}
