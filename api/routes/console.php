<?php

use Illuminate\Support\Facades\Artisan;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Schedule;
use Illuminate\Support\Facades\Validator;

Artisan::command('learning-audio:queue {--backfill} {--retry-errors}', function () {
    $service = app(\App\Services\LearningNarration::class);
    if ($this->option('backfill')) {
        foreach (['materials' => 'material', 'questions' => 'question'] as $table => $kind) {
            foreach (DB::table($table)->orderBy('id')->cursor() as $row) $service->sync($kind, $row->id);
        }
        foreach (['practice', 'diagnostic'] as $kind) {
            foreach (DB::table($kind.'_attempt_answers')->cursor() as $row) {
                $service->ensure($row->prompt_snapshot);
                $service->ensure($row->stimulus_text_snapshot ?? '');
            }
        }
    }
    if ($this->option('retry-errors')) DB::table('learning_audio')->where('status', 'error')->update(['status' => 'pending', 'queued_at' => null, 'error_code' => null]);
    foreach (DB::table('learning_audio')->whereIn('status', ['pending', 'processing'])->cursor() as $row) $service->enqueue($row->hash);
    $this->info('Antrean audio diperiksa. Tidak ada request Gemini dari perintah ini.');
});
Schedule::command('learning-audio:queue')->everyMinute()->withoutOverlapping();

Artisan::command('learning-audio:cleanup {--execute}', function () {
    $references = [];
    $fields = ['materials' => ['content'], 'questions' => ['prompt', 'stimulus_text'],
        'practice_attempt_answers' => ['prompt_snapshot', 'stimulus_text_snapshot'],
        'diagnostic_attempt_answers' => ['prompt_snapshot', 'stimulus_text_snapshot']];
    foreach ($fields as $table => $columns) {
        foreach (DB::table($table)->select($columns)->cursor() as $row) {
            foreach ($columns as $column) $references[\App\Services\LearningNarration::hash($row->$column ?? '')] = true;
        }
    }
    $count = 0;
    foreach (DB::table('learning_audio')->where('updated_at', '<', now()->subDays(7))->whereIn('status', ['ready', 'error'])->cursor() as $row) {
        if (isset($references[$row->hash])) continue;
        if ($this->option('execute')) {
            DB::transaction(function () use ($row, $fields) {
                $query = DB::table('learning_audio')->where('hash', $row->hash);
                $locked = $query->lockForUpdate()->first();
                if (!$locked || $locked->lease) return;
                foreach ($fields as $table => $columns) {
                    foreach ($columns as $column) if (DB::table($table)->where($column, $locked->text)->exists()) return;
                }
                if (!preg_match('/^[a-f0-9]{64}$/D', $row->hash)) throw new RuntimeException('Invalid audio hash.');
                if (!\Illuminate\Support\Facades\Storage::disk('local')->deleteDirectory('learning-audio/'.$row->hash)) throw new RuntimeException('Audio cleanup failed.');
                $query->delete();
            });
        }
        $count++;
    }
    $this->info(($this->option('execute') ? 'Dibersihkan: ' : 'Dry-run, kandidat: ').$count);
});

Artisan::command('rekaman:retensi {--dry-run} {--execute} {--notify}', function () {
    if ($this->option('dry-run') && ($this->option('execute') || $this->option('notify'))) {
        $this->error('Use dry-run alone; it never sends notifications or deletes files.');
        return 1;
    }
    try {
        $report = app(\App\Services\RecordingRetention::class)->run((bool) $this->option('execute'), (bool) $this->option('notify'));
        $this->line(json_encode($report, JSON_THROW_ON_ERROR));
        return 0;
    } catch (\Throwable $error) {
        $this->error($error->getMessage());
        return 1;
    }
})->purpose('Preview retention by default; approved execution requires explicit flags.');

$retentionCommand = 'rekaman:retensi';
if (config('recordings.policy_approved') === true) {
    if (config('recordings.delete_enabled') === true) $retentionCommand .= ' --execute';
    if (config('recordings.notify_enabled') === true) $retentionCommand .= ' --notify';
}
Schedule::command($retentionCommand)->daily()->withoutOverlapping();

Artisan::command('release:check', function () {
    $issues = app(\App\Services\ProductionConfiguration::class)->issues();
    $this->line(json_encode(['ready' => !$issues, 'issues' => $issues], JSON_THROW_ON_ERROR));
    return $issues ? 1 : 0;
})->purpose('Validate production configuration without disclosing secrets or changing data.');

Artisan::command('guru:buat {username} {nama}', function () {
    $password = $this->secret('Kata sandi awal (minimal 8 karakter)');
    $input = ['username' => $this->argument('username'), 'name' => $this->argument('nama'), 'password' => $password];
    $validator = Validator::make($input, [
        'username' => 'required|string|max:50|unique:users', 'name' => 'required|string|max:100', 'password' => 'required|string|min:8|max:72',
    ]);
    if ($validator->fails()) {
        $this->error($validator->errors()->first());

        return 1;
    }
    if ($password !== $this->secret('Ulangi kata sandi awal')) {
        $this->error('Kata sandi berbeda.');

        return 1;
    }
    DB::table('users')->insert(['username' => $input['username'], 'name' => $input['name'], 'role' => 'guru',
        'password_hash' => Hash::make($password)]);
    $this->info('Akun guru dibuat.');

    return 0;
})->purpose('Buat akun guru melalui terminal server.');

Artisan::command('materi:literasi-awal {username}', function () {
    $added = DB::transaction(function () {
        $teacher = DB::table('users')->where('username', $this->argument('username'))
            ->where('role', 'guru')->where('status', 'aktif')->lockForUpdate()->firstOrFail();
        $count = 0;
        foreach (require database_path('data/literasi_awal.php') as [$title, $aspect, $level, $text, $prompt, $choices, $answer, $oral]) {
            // Abaikan judul yang sudah dimiliki guru agar suntingannya tetap utuh.
            if (DB::table('materials')->where('teacher_id', $teacher->id)->where('title', $title)->exists()) continue;
            $base = ['teacher_id' => $teacher->id, 'aspect_code' => $aspect, 'level' => $level, 'ai_generated' => 1];
            $materialId = DB::table('materials')->insertGetId($base + ['title' => $title, 'content' => $text, 'status' => 'draft']);
            $question = $base + ['material_id' => $materialId, 'usage_scope' => 'practice', 'review_status' => 'draft'];
            $questionId = DB::table('questions')->insertGetId($question + ['question_type' => 'multiple_choice', 'prompt' => $prompt]);
            foreach ($choices as $i => $choice) {
                DB::table('question_options')->insert(['question_id' => $questionId, 'position' => $i + 1,
                    'option_text' => $choice, 'is_correct' => $choice === $answer]);
            }
            DB::table('questions')->insert($question + ['question_type' => 'oral_reading', 'prompt' => 'Bacalah dengan suara jelas: '.$oral, 'target_text' => $oral]);
            $count++;
        }
        return $count;
    });
    $this->info("$added materi draf ditambahkan. Periksa soal di Bank Soal dan aktifkan materi di Bank Materi.");
})->purpose('Tambahkan paket latihan literasi awal untuk satu guru. Judul yang sudah ada dilewati.');

Artisan::command('materi:menyimak {username}', function () {
    $added = DB::transaction(function () {
        $teacher = DB::table('users')->where('username', $this->argument('username'))
            ->where('role', 'guru')->where('status', 'aktif')->lockForUpdate()->firstOrFail();
        $title = 'Dengarkan suku kata awal';
        if (DB::table('materials')->where('teacher_id', $teacher->id)->where('title', $title)->exists()) return false;
        $base = ['teacher_id' => $teacher->id, 'aspect_code' => 'suku_kata', 'level' => 1, 'ai_generated' => 1];
        $material = DB::table('materials')->insertGetId($base + ['title' => $title,
            'content' => 'Putar bunyi, lalu pilih suku kata pertama dari kata yang kamu dengar.', 'status' => 'draft']);
        foreach ([['b', ['bu', 'ba', 'ku'], 'bu'], ['p', ['pa', 'sang', 'pi'], 'pi'], ['t', ['ti', 'to', 'pi'], 'to']] as [$clip, $choices, $answer]) {
            $question = DB::table('questions')->insertGetId($base + ['material_id' => $material,
                'usage_scope' => 'practice', 'review_status' => 'draft', 'question_type' => 'multiple_choice',
                'prompt' => 'Apa suku kata awal kata yang kamu dengar?', 'stimulus_asset_key' => "audio/alphabet/words/$clip.mp3"]);
            foreach ($choices as $i => $choice) {
                DB::table('question_options')->insert(['question_id' => $question, 'position' => $i + 1,
                    'option_text' => $choice, 'is_correct' => $choice === $answer]);
            }
        }
        return true;
    });
    $this->info($added ? 'Materi dan 3 soal menyimak ditambahkan sebagai draf.' : 'Materi sudah ada; tidak diubah.');
})->purpose('Tambahkan latihan menyimak suku kata awal untuk satu guru.');
