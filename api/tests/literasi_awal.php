<?php

// php tests/literasi_awal.php (dari api/); semua perubahan pengujian di-rollback.
use Illuminate\Contracts\Console\Kernel;
use Illuminate\Support\Facades\Artisan;
use Illuminate\Support\Facades\DB;

require __DIR__.'/../vendor/autoload.php';
$app = require __DIR__.'/../bootstrap/app.php';
$app->make(Kernel::class)->bootstrap();
if (! $app->environment(['local', 'testing'])) throw new RuntimeException('Hanya untuk database uji/lokal.');
DB::beginTransaction();
try {
    $username = 'uji-literasi-'.bin2hex(random_bytes(5));
    $id = DB::table('users')->insertGetId(['role' => 'guru', 'name' => 'Uji literasi', 'username' => $username, 'password_hash' => password_hash(bin2hex(random_bytes(16)), PASSWORD_DEFAULT)]);
    for ($i = 0; $i < 2; $i++) {
        if (Artisan::call('materi:literasi-awal', ['username' => $username]) !== 0) throw new RuntimeException('Impor gagal.');
    }
    $materials = DB::table('materials')->where('teacher_id', $id)->where('status', 'draft')->get();
    if ($materials->count() !== 6) throw new RuntimeException('Jumlah materi salah setelah impor ulang.');
    foreach ($materials as $material) {
        $questions = DB::table('questions')->where('material_id', $material->id)->where('aspect_code', $material->aspect_code)
            ->where('level', $material->level)->where('usage_scope', 'practice')->where('review_status', 'draft')->get();
        $choice = $questions->where('question_type', 'multiple_choice')->sole();
        if (!$questions->where('question_type', 'oral_reading')->sole()->target_text || DB::table('question_options')->where('question_id', $choice->id)->where('is_correct', 1)->count() !== 1) {
            throw new RuntimeException('Target lisan atau kunci soal tidak valid: '.$material->title);
        }
    }
    echo "OK: 6 materi dan 12 soal setelah dua impor.\n";
} finally {
    DB::rollBack();
}
