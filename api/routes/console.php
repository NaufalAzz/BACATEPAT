<?php

use Illuminate\Support\Facades\Artisan;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Schedule;
use Illuminate\Support\Facades\Validator;

Artisan::command('supertonic:activate-reviewed {--execute}', function () {
    $root = dirname(base_path());
    $reviewDir = $root.'/.runtime/supertonic/review-pending';
    $manifestPath = $reviewDir.'/manifest.json';
    $decisionsPath = $reviewDir.'/review-decisions.json';
    if (!is_file($manifestPath) || !is_file($decisionsPath)) {
        $this->error('Manifest atau keputusan review lokal belum tersedia.');
        return 1;
    }
    try {
        $manifest = json_decode(file_get_contents($manifestPath), true, 512, JSON_THROW_ON_ERROR);
        $decisions = json_decode(file_get_contents($decisionsPath), true, 512, JSON_THROW_ON_ERROR);
    } catch (Throwable) {
        $this->error('Manifest atau keputusan review tidak dapat dibaca.');
        return 1;
    }
    if (($manifest['provider'] ?? null) !== 'supertonic-3') {
        $this->error('Provider manifest tidak sesuai.');
        return 1;
    }
      $pending = collect($manifest['items'] ?? [])->filter(fn ($item) => in_array($item['kind'] ?? null, ['material', 'animation'], true) && empty($item['ready_reference']));
      $approved = $pending->filter(fn ($item) => ($decisions[$item['kind'].':'.$item['id'].':'.($item['step'] ?? 0)]['status'] ?? null) === 'approved');
      $storage = Illuminate\Support\Facades\Storage::disk('local');
      $prepared = [];
      foreach ($approved as $item) {
          $text = (string) ($item['text'] ?? '');
          $decision = $decisions[$item['kind'].':'.$item['id'].':'.($item['step'] ?? 0)];
          $clip = $reviewDir.'/clips/'.($item['sha256'] ?? '').'.mp3';
          if ($text === '' || !preg_match('/^[a-f0-9]{64}$/D', (string) ($item['sha256'] ?? '')) ||
              !hash_equals((string) $item['sha256'], hash('sha256', $text)) || !is_file($clip) ||
              !hash_equals((string) ($decision['sha256'] ?? ''), (string) $item['sha256']) ||
              !hash_equals((string) ($decision['audio_sha256'] ?? ''), hash_file('sha256', $clip))) {
              $this->error('Teks, keputusan manual, atau checksum klip tidak cocok; tidak ada perubahan diterapkan.');
              return 1;
          }
          $entry = ['kind' => $item['kind'], 'id' => (int) $item['id'], 'step' => (int) ($item['step'] ?? 0),
              'text' => $text, 'clip' => $clip, 'hash' => \App\Services\LearningNarration::supertonicHash($text)];
          $material = DB::table('materials')->where('id', $entry['id'])->first(['content', 'content_blocks']);
          if (!$material) {
              $this->error('Materi '.$entry['id'].' tidak ditemukan; tidak ada perubahan diterapkan.');
              return 1;
          }
          if ($entry['kind'] === 'material') {
              if (!hash_equals((string) $material->content, $text)) {
                  $this->error('Isi materi berubah atau tidak cocok untuk ID '.$entry['id'].'; tidak ada perubahan diterapkan.');
                  return 1;
              }
          } else {
              try { $blocks = json_decode($material->content_blocks ?? '[]', true, 512, JSON_THROW_ON_ERROR); }
              catch (Throwable) { $blocks = null; }
              $steps = [];
              foreach (is_array($blocks) ? $blocks : [] as $blockIndex => $block) {
                  if (($block['jenis'] ?? null) !== 'animation' || !is_array($block['steps'] ?? null)) continue;
                  foreach ($block['steps'] as $stepIndex => $step) $steps[] = ['block' => $blockIndex, 'step' => $stepIndex, 'data' => $step];
              }
              $target = $steps[$entry['step'] - 1] ?? null;
              if (!$target || !hash_equals((string) ($target['data']['caption'] ?? ''), $text)) {
                  $this->error('Caption animasi tidak cocok untuk materi '.$entry['id'].' langkah '.$entry['step'].'; tidak ada perubahan diterapkan.');
                  return 1;
              }
              $existing = $target['data']['audio_ref'] ?? null;
              if ($existing && (($existing['provider'] ?? null) !== 'supertonic-3' || ($existing['hash'] ?? null) !== $entry['hash'])) {
                  $this->error('Referensi audio berbeda telah dipasang pada langkah '.$entry['step'].'; tidak ada perubahan diterapkan.');
                  return 1;
              }
              $entry['block_index'] = $target['block'];
              $entry['step_index'] = $target['step'];
          }
          $relative = 'learning-audio/'.$entry['hash'].'/audio.mp3';
          $absolute = $storage->path($relative);
          if (is_file($absolute) && !hash_equals(hash_file('sha256', $absolute), hash_file('sha256', $clip))) {
              $this->error('File provider yang sudah ada berbeda; tidak ada perubahan diterapkan.');
              return 1;
          }
          if (DB::table('jobs')->where('queue', 'learning-audio')->where('payload', 'like', '%'.$entry['hash'].'%')->exists()) {
              $this->error('Klip ini masih memiliki job antrean; tidak ada job yang disentuh dan aktivasi dibatalkan.');
              return 1;
          }
          $prepared[] = $entry;
      }
      $materialCount = $prepared ? count(array_filter($prepared, fn ($entry) => $entry['kind'] === 'material')) : 0;
      $animationCount = count($prepared) - $materialCount;
      $this->line(($this->option('execute') ? 'Mode aktivasi' : 'Dry-run').': '.$materialCount.' narasi materi dan '.$animationCount.' langkah animasi disetujui manual; '.($pending->count() - $approved->count()).' belum disetujui/ditolak.');
      if (!$prepared || !$this->option('execute')) {
          if ($prepared) $this->comment('Belum ada perubahan. Tambahkan --execute setelah meninjau keputusan manual.');
          return 0;
      }
      $createdFiles = [];
      try {
          DB::transaction(function () use ($prepared, $storage, &$createdFiles) {
              foreach ($prepared as $entry) {
                  $relative = 'learning-audio/'.$entry['hash'].'/audio.mp3';
                  $absolute = $storage->path($relative);
                  $rowQuery = DB::table('learning_audio')->where('hash', $entry['hash']);
                  $row = $rowQuery->lockForUpdate()->first();
                  if ($row && (!hash_equals((string) $row->text, $entry['text']) || $row->status === 'processing' || ($row->lease_until && now()->parse($row->lease_until)->isFuture()))) {
                      throw new RuntimeException('Provider row sedang diproses atau teksnya berbeda.');
                  }
                  if (!is_file($absolute)) {
                      if (!$storage->put($relative, file_get_contents($entry['clip']))) throw new RuntimeException('Penyimpanan audio gagal.');
                      $createdFiles[] = $relative;
                  }
                  $values = ['text' => $entry['text'], 'status' => 'ready', 'error_code' => null,
                      'available_at' => null, 'queued_at' => null, 'updated_at' => now()];
                  if ($row) $rowQuery->update($values);
                  else DB::table('learning_audio')->insert($values + ['hash' => $entry['hash'], 'created_at' => now()]);
                  if ($entry['kind'] === 'animation') {
                      $materialQuery = DB::table('materials')->where('id', $entry['id']);
                      $material = $materialQuery->lockForUpdate()->first(['content_blocks']);
                      $blocks = json_decode($material->content_blocks ?? '[]', true, 512, JSON_THROW_ON_ERROR);
                      $step = &$blocks[$entry['block_index']]['steps'][$entry['step_index']];
                      if (!hash_equals((string) ($step['caption'] ?? ''), $entry['text'])) throw new RuntimeException('Caption berubah saat aktivasi.');
                      $oldRef = $step['audio_ref'] ?? null;
                      if ($oldRef && (($oldRef['provider'] ?? null) !== 'supertonic-3' || ($oldRef['hash'] ?? null) !== $entry['hash'])) throw new RuntimeException('Referensi langkah berubah saat aktivasi.');
                      $step['audio_ref'] = ['provider' => 'supertonic-3', 'hash' => $entry['hash']];
                      unset($step);
                      $materialQuery->update(['content_blocks' => json_encode($blocks, JSON_UNESCAPED_UNICODE | JSON_THROW_ON_ERROR), 'updated_at' => now()]);
                  }
              }
          });
      } catch (Throwable $error) {
          foreach ($createdFiles as $file) $storage->delete($file);
          $this->error('Aktivasi dibatalkan tanpa mengubah antrean: '.$error->getMessage());
          return 1;
      }
      $this->info('Aktif: '.$materialCount.' narasi materi dan '.$animationCount.' langkah animasi. Antrean lama tidak dihapus atau diproses.');
    return 0;
  })->purpose('Aktifkan hanya audio Supertonic yang disetujui manual; default dry-run.');

Artisan::command('learning-audio:queue {--backfill} {--retry-errors}', function () {
    $service = app(\App\Services\LearningNarration::class);
    if ($this->option('backfill')) {
        foreach (['materials' => 'material', 'questions' => 'question'] as $table => $kind) {
            foreach (DB::table($table)->orderBy('id')->cursor() as $row) $service->sync($kind, $row->id);
        }
        foreach (['practice', 'diagnostic'] as $kind) {
            foreach (DB::table($kind.'_attempt_answers as answers')
                ->join($kind.'_attempts as attempts', 'attempts.id', '=', 'answers.'.$kind.'_attempt_id')
                ->join('classes', 'classes.id', '=', 'attempts.class_id')
                ->whereNotIn('classes.teacher_id', DB::table('users')->where('username', 'like', 'public-demo-%')->select('id'))
                ->select('answers.*')->cursor() as $row) {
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
    $hasAnimationReference = static function (string $hash): bool {
        foreach (DB::table('materials')->select('content_blocks')->cursor() as $material) {
            try { $blocks = json_decode($material->content_blocks ?? '[]', true, 512, JSON_THROW_ON_ERROR); }
            catch (Throwable) { continue; }
            foreach (is_array($blocks) ? $blocks : [] as $block) {
                if (($block['jenis'] ?? null) !== 'animation') continue;
                foreach ($block['steps'] ?? [] as $step) {
                    $ref = $step['audio_ref'] ?? null;
                    if (($ref['provider'] ?? null) === 'supertonic-3' && ($ref['hash'] ?? null) === $hash) return true;
                }
            }
        }
        return false;
    };
    $fields = ['materials' => ['content'], 'questions' => ['prompt', 'stimulus_text'],
        'practice_attempt_answers' => ['prompt_snapshot', 'stimulus_text_snapshot'],
        'diagnostic_attempt_answers' => ['prompt_snapshot', 'stimulus_text_snapshot']];
    foreach ($fields as $table => $columns) {
        foreach (DB::table($table)->select($columns)->cursor() as $row) {
            foreach ($columns as $column) $references[\App\Services\LearningNarration::hash($row->$column ?? '')] = true;
        }
    }
    foreach (DB::table('materials')->select('content_blocks')->cursor() as $material) {
        try { $blocks = json_decode($material->content_blocks ?? '[]', true, 512, JSON_THROW_ON_ERROR); }
        catch (Throwable) { continue; }
        foreach (is_array($blocks) ? $blocks : [] as $block) {
            if (($block['jenis'] ?? null) !== 'animation') continue;
            foreach ($block['steps'] ?? [] as $step) {
                $ref = $step['audio_ref'] ?? null;
                if (($ref['provider'] ?? null) === 'supertonic-3' && is_string($ref['hash'] ?? null)) $references[$ref['hash']] = true;
            }
        }
    }
    $count = 0;
    foreach (DB::table('learning_audio')->where('updated_at', '<', now()->subDays(7))->whereIn('status', ['ready', 'error'])->cursor() as $row) {
        if (isset($references[$row->hash])) continue;
        if ($this->option('execute')) {
            DB::transaction(function () use ($row, $fields, $hasAnimationReference) {
                $query = DB::table('learning_audio')->where('hash', $row->hash);
                $locked = $query->lockForUpdate()->first();
                if (!$locked || $locked->lease) return;
                foreach ($fields as $table => $columns) {
                    foreach ($columns as $column) if (DB::table($table)->where($column, $locked->text)->exists()) return;
                }
                if ($hasAnimationReference($locked->hash)) return;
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

Artisan::command('demo:cleanup {--limit=20}', function () {
    $limit = max(1, min(100, (int) $this->option('limit')));
    $this->info('Sesi demo kedaluwarsa dibersihkan: '.app(\App\Services\DemoWorkspace::class)->cleanup($limit));
})->purpose('Bersihkan hanya ruang demo yang telah kedaluwarsa.');

Schedule::command('demo:cleanup --limit=20')->hourly()->withoutOverlapping();
