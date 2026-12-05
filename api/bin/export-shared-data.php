<?php

use Illuminate\Support\Facades\DB;

require __DIR__.'/../vendor/autoload.php';
$app = require __DIR__.'/../bootstrap/app.php';
$app->make(Illuminate\Contracts\Console\Kernel::class)->bootstrap();

if (!app()->environment(['local', 'testing'])) {
    throw new RuntimeException('Export hanya untuk lingkungan local/testing.');
}
$excluded = ['learning_audio', 'learning_audio_quota', 'migrations', 'personal_access_tokens', 'password_reset_tokens', 'sessions', 'cache', 'cache_locks', 'jobs', 'job_batches', 'failed_jobs'];
$directory = dirname(__DIR__, 2).'/database/private';
if (!is_dir($directory)) mkdir($directory, 0700, true);
$path = $directory.'/shared-data.json';
if (file_exists($path)) throw new RuntimeException('Pindahkan snapshot lama sebelum membuat snapshot baru.');
$tables = DB::transaction(function () use ($excluded) {
    $tables = [];
    foreach (DB::select('SHOW FULL TABLES WHERE Table_type = \'BASE TABLE\'') as $table) {
        $name = array_values((array) $table)[0];
        if (in_array($name, $excluded, true)) continue;
        $columns = array_values(array_map(fn ($column) => $column->Field, array_filter(
            DB::select('SHOW COLUMNS FROM `'.str_replace('`', '``', $name).'`'),
            fn ($column) => !str_contains($column->Extra, 'GENERATED')
        )));
        $tables[$name] = DB::table($name)->get($columns)->map(fn ($row) => (array) $row)->all();
    }
    return $tables;
});
$json = json_encode(['version' => 1, 'tables' => $tables], JSON_THROW_ON_ERROR | JSON_PRETTY_PRINT | JSON_UNESCAPED_UNICODE);
if (file_put_contents($path, $json, LOCK_EX) === false) throw new RuntimeException('Gagal menyimpan snapshot.');
echo count($tables).' tables, '.array_sum(array_map('count', $tables))." rows exported to database/private/shared-data.json\n";
echo "Private recording files are separate; no tokens or queue jobs exported.\n";
