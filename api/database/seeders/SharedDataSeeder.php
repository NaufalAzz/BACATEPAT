<?php

namespace Database\Seeders;

use Illuminate\Database\Seeder;
use Illuminate\Support\Facades\DB;
use RuntimeException;

class SharedDataSeeder extends Seeder
{
    public function run(): void
    {
        if (!app()->environment(['local', 'testing'])) {
            throw new RuntimeException('Snapshot hanya boleh diimpor pada local/testing.');
        }
        $path = base_path('../database/private/shared-data.json');
        if (!is_file($path)) throw new RuntimeException('Salin snapshot privat ke database/private/shared-data.json terlebih dahulu.');
        $snapshot = json_decode(file_get_contents($path), true, 512, JSON_THROW_ON_ERROR);
        if (($snapshot['version'] ?? null) !== 1 || !is_array($snapshot['tables'] ?? null)) {
            throw new RuntimeException('Format snapshot tidak didukung.');
        }
        $excluded = ['learning_audio', 'learning_audio_quota', 'migrations', 'personal_access_tokens', 'password_reset_tokens', 'sessions', 'cache', 'cache_locks', 'jobs', 'job_batches', 'failed_jobs'];
        $available = array_map(fn ($row) => array_values((array) $row)[0], DB::select('SHOW FULL TABLES WHERE Table_type = \'BASE TABLE\''));
        foreach ($available as $table) {
            if ($table !== 'learning_audio_quota' && $table !== 'migrations' && $table !== 'learning_aspects' && DB::table($table)->exists()) {
                throw new RuntimeException('Gunakan database kosong yang baru dimigrasi. Tabel terisi: '.$table);
            }
        }
        foreach ($snapshot['tables'] as $table => $rows) {
            if (!in_array($table, $available, true) || in_array($table, $excluded, true) || !is_array($rows)) {
                throw new RuntimeException('Tabel snapshot tidak diizinkan.');
            }
        }
        DB::statement('SET FOREIGN_KEY_CHECKS=0');
        try {
            DB::transaction(function () use ($snapshot) {
                foreach ($snapshot['tables'] as $table => $rows) {
                    if ($table === 'learning_aspects') DB::table($table)->delete();
                    foreach (array_chunk($rows, 100) as $chunk) DB::table($table)->insert($chunk);
                }
                // MySQL does not recheck old rows when foreign-key checks resume.
                $keys = DB::select('SELECT TABLE_NAME, COLUMN_NAME, REFERENCED_TABLE_NAME, REFERENCED_COLUMN_NAME FROM information_schema.KEY_COLUMN_USAGE WHERE TABLE_SCHEMA = DATABASE() AND REFERENCED_TABLE_NAME IS NOT NULL');
                foreach ($keys as $key) {
                    $missing = DB::table($key->TABLE_NAME.' as child')
                        ->leftJoin($key->REFERENCED_TABLE_NAME.' as parent', 'child.'.$key->COLUMN_NAME, '=', 'parent.'.$key->REFERENCED_COLUMN_NAME)
                        ->whereNotNull('child.'.$key->COLUMN_NAME)->whereNull('parent.'.$key->REFERENCED_COLUMN_NAME)->exists();
                    if ($missing) throw new RuntimeException('Relasi snapshot tidak lengkap: '.$key->TABLE_NAME);
                }
            });
        } finally {
            DB::statement('SET FOREIGN_KEY_CHECKS=1');
        }
    }
}
