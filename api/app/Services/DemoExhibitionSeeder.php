<?php

namespace App\Services;

use App\Http\Controllers\EssayAssessmentController;
use Illuminate\Support\Carbon;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Storage;
use Illuminate\Support\Str;

/** Seed realistic, short-lived exhibition data inside one isolated demo workspace. */
final class DemoExhibitionSeeder
{
    private array $attachmentMap = [];
    private array $materialLookup = [];

    public function seed(int $teacher, int $primaryStudent, array $classes, array $studentsByClass, bool $includeStudio): void
    {
        $sourceUsername = (string) config('demo.source_teacher_username');
        abort_unless($sourceUsername !== '', 503, 'Sumber kurikulum demo belum dikonfigurasi.');
        $sourceTeacher = DB::table('users')->where('username', $sourceUsername)->first();
        abort_unless($sourceTeacher, 503, 'Materi demo belum tersedia.');
        $sourceMaterials = DB::table('materials')->where('teacher_id', $sourceTeacher->id)->where('status', 'active')->orderBy('aspect_code')->orderBy('level')->orderBy('id')->get();
        abort_unless($sourceMaterials->count() === 12, 503, 'Kurikulum demo belum lengkap.');

        $this->attachmentMap = [];
        $this->materialLookup = [];
        $materials = $this->copyMaterials($sourceMaterials, $teacher, $classes);
        $sourceQuestions = DB::table('questions')->where('teacher_id', $sourceTeacher->id)
            ->whereIn('material_id', $sourceMaterials->pluck('id'))->where('review_status', 'approved')->orderBy('id')->get();
        $audioIds = $this->audioAttachments($teacher);
        $questions = $this->copyQuestions($sourceQuestions, $teacher, $materials);
        $questions = $this->fillQuestionBank($questions, $teacher, $materials, $audioIds);

        abort_unless(count($materials) === 12 && count($questions) === 80, 503, 'Konten demo belum lengkap.');
        foreach (DemoQuestionCatalog::TARGETS as $type => $expected) {
            abort_unless(collect($questions)->where('question_type', $type)->count() === $expected, 503, 'Bank soal demo belum lengkap.');
        }

        $this->diagnostics($teacher, $classes, $questions, $studentsByClass);
        $this->assignments($teacher, $classes, $studentsByClass, $materials, $questions);
        $this->practiceHistory($studentsByClass, $materials, $questions);
        $this->assessmentSamples($teacher, $studentsByClass, $questions);
        $this->materialCompletions($studentsByClass, $materials);
        if ($includeStudio) $this->studioSamples($teacher);
    }

    private function copyMaterials($sourceRows, int $teacher, array $classes): array
    {
        $columns = array_flip(\Illuminate\Support\Facades\Schema::getColumnListing('materials'));
        $map = [];
        foreach ($sourceRows as $source) {
            $row = (array) $source;
            unset($row['id']);
            $row = array_intersect_key($row, $columns);
            $row['teacher_id'] = $teacher;
            $row['status'] = 'active';
            $row['cover_attachment_id'] = $this->cloneAttachment($row['cover_attachment_id'] ?? null, $teacher);
            $blocks = $this->decode($row['content_blocks'] ?? null, []);
            foreach ($blocks as &$block) {
                if (is_array($block) && isset($block['lampiran_id'])) {
                    $block['lampiran_id'] = $this->cloneAttachment($block['lampiran_id'], $teacher);
                }
            }
            unset($block);
            $row['content_blocks'] = $row['content_blocks'] === null ? null : json_encode($blocks, JSON_UNESCAPED_UNICODE | JSON_THROW_ON_ERROR);
            $row['created_at'] = now();
            $row['updated_at'] = now();
            $id = DB::table('materials')->insertGetId($row);
            foreach ($classes as $classId) DB::table('material_classes')->insert(['material_id' => $id, 'class_id' => $classId]);
            $map[$source->id] = $id;
            $this->materialLookup[$source->aspect_code][(int) $source->level] ??= $id;
        }
        return $map;
    }

    private function copyQuestions($sourceRows, int $teacher, array $materials): array
    {
        $columns = array_flip(\Illuminate\Support\Facades\Schema::getColumnListing('questions'));
        $copied = [];
        $counts = [];
        foreach ($sourceRows as $source) {
            $target = DemoQuestionCatalog::TARGETS[$source->question_type] ?? 0;
            if (($counts[$source->question_type] ?? 0) >= $target || !isset($materials[$source->material_id])) continue;
            $row = array_intersect_key((array) $source, $columns);
            unset($row['id']);
            $row['teacher_id'] = $teacher;
            $row['material_id'] = $materials[$source->material_id];
            $row['reviewed_by_teacher_id'] = $teacher;
            $row['reviewed_at'] = now();
            $assessment = $this->decode($row['assessment'] ?? null, []);
            foreach (['audio_id', 'gambar_id'] as $field) {
                if (!empty($assessment[$field])) $assessment[$field] = $this->cloneAttachment($assessment[$field], $teacher);
            }
            if (array_key_exists('assessment', $row)) $row['assessment'] = json_encode($assessment, JSON_UNESCAPED_UNICODE | JSON_THROW_ON_ERROR);
            $row['created_at'] = now();
            $row['updated_at'] = now();
            $id = DB::table('questions')->insertGetId($row);
            $question = clone $source;
            $question->id = $id;
            $question->teacher_id = $teacher;
            $question->material_id = $row['material_id'];
            $question->assessment = $row['assessment'] ?? null;
            $question->reviewed_by_teacher_id = $teacher;
            $question->reviewed_at = $row['reviewed_at'];
            $question->snapshot_options = $this->copyOptions((int) $source->id, $id);
            $copied[] = $question;
            $counts[$source->question_type] = ($counts[$source->question_type] ?? 0) + 1;
        }
        return $copied;
    }

    private function fillQuestionBank(array $copied, int $teacher, array $materials, array $audioIds): array
    {
        $counts = collect($copied)->countBy('question_type')->all();
        $catalog = DemoQuestionCatalog::all($audioIds);
        foreach ($catalog as $spec) {
            $type = $spec['type'];
            if (($counts[$type] ?? 0) >= DemoQuestionCatalog::TARGETS[$type]) continue;
            $materialId = $this->materialFor($materials, $spec['aspect'], $spec['level']);
            $assessment = $spec['assessment'];
            $values = [
                'teacher_id' => $teacher, 'material_id' => $materialId, 'aspect_code' => $spec['aspect'],
                'level' => $spec['level'], 'question_type' => $type,
                'usage_scope' => in_array($type, ['essay', 'oral_reading'], true) ? 'practice' : 'both',
                'prompt' => $spec['prompt'], 'stimulus_text' => $spec['stimulus'], 'stimulus_asset_key' => null,
                'target_text' => $spec['target'], 'hint' => null,
                'explanation' => in_array($type, ['multiple_choice', 'audio_comprehension', 'true_false'], true)
                    ? 'Perhatikan bunyi, bagian kata, atau urutan kalimat sebelum memilih.' : null,
                'ai_generated' => false, 'review_status' => 'approved', 'reviewed_by_teacher_id' => $teacher,
                'reviewed_at' => now(), 'assessment' => json_encode($assessment, JSON_UNESCAPED_UNICODE | JSON_THROW_ON_ERROR),
                'created_at' => now(), 'updated_at' => now(),
            ];
            if ($type === 'audio_comprehension') {
                $assessment['audio_id'] = $spec['assessment']['audio_id'];
                $values['assessment'] = json_encode($assessment, JSON_UNESCAPED_UNICODE | JSON_THROW_ON_ERROR);
            }
            $id = DB::table('questions')->insertGetId($values);
            $optionRows = [];
            foreach ($spec['options'] as $position => $option) {
                $optionRows[] = ['question_id' => $id, 'position' => $position + 1, 'option_text' => $option,
                    'option_asset_key' => null, 'is_correct' => $option === $spec['correct']];
            }
            if ($optionRows) DB::table('question_options')->insert($optionRows);
            $question = (object) ($values + ['id' => $id]);
            $question->snapshot_options = collect($optionRows)->map(fn ($row) => (object) $row);
            $copied[] = $question;
            $counts[$type] = ($counts[$type] ?? 0) + 1;
        }
        return $copied;
    }

    private function diagnostics(int $teacher, array $classes, array $questions, array $studentsByClass): array
    {
        $byAspect = collect($questions)->filter(fn ($q) => $q->question_type === 'multiple_choice')->groupBy('aspect_code');
        $tests = [];
        foreach ($classes as $grade => $classId) {
            $diagnosticLevel = $grade === 1 ? 1 : 2;
            $selected = collect(['huruf', 'suku_kata', 'kata', 'kalimat'])->map(function ($aspect) use ($byAspect, $diagnosticLevel) {
                $pool = $byAspect->get($aspect, collect());
                return $pool->firstWhere('level', $diagnosticLevel) ?? $pool->first();
            })->filter()->values();
            abort_unless($selected->count() === 4, 503, 'Contoh diagnostik per aspek belum lengkap.');
            foreach ([['Tes membaca awal · Kelas '.$grade, 'active'], ['Riwayat tes diagnostik · Kelas '.$grade, 'finished']] as [$title, $status]) {
                $testId = DB::table('diagnostic_tests')->insertGetId([
                    'teacher_id' => $teacher, 'class_id' => $classId, 'title' => $title, 'status' => $status,
                    'activated_at' => now()->subDays(30), 'finished_at' => $status === 'finished' ? now()->subDays(29) : null,
                    'created_at' => now()->subDays(30), 'updated_at' => now(),
                ]);
                foreach ($selected as $position => $q) DB::table('diagnostic_test_questions')->insert([
                    'diagnostic_test_id' => $testId, 'question_id' => $q->id, 'position' => $position + 1,
                ]);
                if ($status === 'active') $tests[$grade] = ['id' => $testId, 'questions' => $selected];
                else $tests[$grade]['history'] = ['id' => $testId, 'questions' => $selected];
            }
        }

        foreach ($studentsByClass as $grade => $studentIds) {
            foreach ($studentIds as $index => $studentId) {
                $when = now()->subDays(29);
                Carbon::setTestNow($when);
                try {
                    $test = $tests[$grade]['history'];
                    $id = DB::table('diagnostic_attempts')->insertGetId([
                        'student_id' => $studentId, 'class_id' => $classes[$grade], 'diagnostic_test_id' => $test['id'],
                        'status' => 'in_progress', 'started_at' => now(), 'created_at' => now(), 'updated_at' => now(),
                    ]);
                    AttemptQuestions::Diagnostic->snapshot($id, $test['questions']);
                    foreach ($test['questions'] as $position => $q) {
                        $options = collect($q->snapshot_options ?? DB::table('question_options')->where('question_id', $q->id)->orderBy('position')->get());
                        $correct = $options->firstWhere('is_correct', 1)?->option_text;
                        $answer = $index % 4 === 0 && $position === 0 ? $options->first(fn ($option) => !$option->is_correct)?->option_text : $correct;
                        AttemptQuestions::Diagnostic->saveChoice($id, $q->id, $answer);
                    }
                    $answers = DB::table('diagnostic_attempt_answers')->where('diagnostic_attempt_id', $id)->get();
                    $scores = $answers->groupBy('aspect_code')->map(fn ($rows) => round($rows->avg('score'), 2));
                    $attempt = DB::table('diagnostic_attempts')->find($id);
                    app(DiagnosticPlacement::class)->apply($attempt, $scores);
                    DB::table('diagnostic_attempts')->where('id', $id)->update([
                        'status' => 'completed', 'overall_score' => round($scores->avg(), 2), 'finished_at' => now(), 'updated_at' => now(),
                    ]);
                } finally { Carbon::setTestNow(); }
            }
        }
        return $tests;
    }

    private function assignments(int $teacher, array $classes, array $studentsByClass, array $materials, array $questions): void
    {
        $mc = collect($questions)->where('question_type', 'multiple_choice')->values();
        abort_unless($mc->count() >= 9, 503, 'Soal tugas demo belum cukup.');
        $allByAspect = $mc->groupBy('aspect_code');
        $n = 0;
        $statuses = ['active', 'closed', 'scheduled', 'active', 'draft', 'archived', 'active', 'closed', 'draft'];
        $titles = [
            'Latihan mengenali huruf dan bunyi', 'Ulasan suku kata pekan lalu', 'Persiapan membaca kata',
            'Latihan menyusun kalimat', 'Rancangan penguatan huruf', 'Arsip latihan suku kata',
            'Latihan mengenali kata benda', 'Ulasan kalimat pendek', 'Rancangan membaca huruf',
        ];
        $sequence = ['huruf', 'suku_kata', 'kata', 'kalimat'];
        foreach ($classes as $grade => $classId) {
            foreach (array_slice($statuses, $n, 3) as $status) {
                $aspect = $sequence[$n % count($sequence)];
                $aspectPool = $allByAspect->get($aspect, collect())->values();
                $questionsForTask = $aspectPool->slice((intdiv($n, 4) * 2) % max(1, $aspectPool->count()), 3)->values();
                if ($questionsForTask->count() < 3) $questionsForTask = $aspectPool->take(3)->values();
                abort_unless($questionsForTask->count() === 3, 503, 'Contoh tugas per aspek belum lengkap.');
                $material = DB::table('materials')->where('teacher_id', $teacher)->where('aspect_code', $questionsForTask->first()->aspect_code)->where('level', $questionsForTask->first()->level)->where('status', 'active')->value('id');
                $offset = $n + 1;
                $publish = $status === 'scheduled' ? now()->addDays(3) : ($status === 'draft' ? null : now()->subDays(10 - $offset));
                $deadline = in_array($status, ['closed', 'archived'], true) ? now()->subDays(2) : now()->addDays(7 + $offset);
                $assignmentId = DB::table('assignments')->insertGetId([
                    'teacher_id' => $teacher, 'class_id' => $classId, 'material_id' => $material,
                    'title' => $titles[$n].' - Kelas '.$grade,
                    'instructions' => 'Kerjakan dengan tenang. Bacalah setiap soal sebelum menjawab.', 'status' => $status,
                    'publish_at' => $publish, 'deadline_at' => $deadline, 'duration_minutes' => 15, 'attempt_limit' => 2,
                    'allow_late' => $status === 'closed', 'randomize' => false, 'result_visibility' => 'published',
                    'created_at' => now()->subDays(11 - $offset), 'updated_at' => now(),
                ]);
                foreach ($studentsByClass[$grade] as $studentId) DB::table('assignment_students')->insert(['assignment_id' => $assignmentId, 'student_id' => $studentId]);
                foreach ($questionsForTask as $position => $q) {
                    $snapshot = clone $q;
                    $snapshot->snapshot_options = collect($q->snapshot_options ?? DB::table('question_options')->where('question_id', $q->id)->orderBy('position')->get());
                    $rules = $this->decode($snapshot->assessment, []);
                    $rules['_assignment_points'] = 10;
                    $snapshot->assessment = json_encode($rules, JSON_UNESCAPED_UNICODE);
                    DB::table('assignment_questions')->insert([
                        'assignment_id' => $assignmentId, 'question_id' => $q->id, 'position' => $position + 1,
                        'points' => 10, 'snapshot' => json_encode($snapshot, JSON_UNESCAPED_UNICODE | JSON_THROW_ON_ERROR),
                    ]);
                }
                if ($status === 'active' && $grade === 1) $this->completedAssignment($studentsByClass[1][0], $classId, $assignmentId, $questionsForTask, $material);
                $n++;
            }
        }
    }

    private function completedAssignment(int $studentId, int $classId, int $assignmentId, $questions, int $material): void
    {
        Carbon::setTestNow(now()->subDays(2));
        try {
            $id = DB::table('practice_attempts')->insertGetId([
                'student_id' => $studentId, 'class_id' => $classId, 'assignment_id' => $assignmentId,
                'material_id' => $material, 'material_title_snapshot' => 'Latihan membaca terarah',
                'aspect_code' => $questions->first()->aspect_code, 'level_snapshot' => $questions->first()->level,
                'attempt_number' => 1, 'status' => 'in_progress', 'question_count' => $questions->count(), 'correct_count' => 0,
                'started_at' => now()->subMinutes(12), 'created_at' => now()->subMinutes(12),
            ]);
            AttemptQuestions::Practice->snapshot($id, $questions);
            foreach ($questions as $q) {
                $answer = collect($q->snapshot_options ?? [])->firstWhere('is_correct', true)?->option_text;
                AttemptQuestions::Practice->saveChoice($id, $q->id, $answer);
            }
            $attempt = DB::table('practice_attempts')->find($id);
            app(TeacherAssignments::class)->finish($attempt);
            app(TeacherAssignments::class)->publish(DB::table('practice_attempts')->find($id));
        } finally {
            Carbon::setTestNow();
        }
    }

    private function practiceHistory(array $studentsByClass, array $materials, array $questions): void
    {
        $mcByAspect = collect($questions)->where('question_type', 'multiple_choice')->groupBy('aspect_code');
        $aspects = ['huruf', 'suku_kata', 'kata', 'kalimat'];
        $studentIndex = 0;
        foreach ($studentsByClass as $grade => $studentIds) foreach ($studentIds as $studentId) {
            foreach ([29, 17, 8, 2] as $attemptIndex => $daysAgo) {
                $aspect = $aspects[($attemptIndex + $studentIndex) % 4];
                $pool = $mcByAspect->get($aspect, collect())->values();
                $first = $pool[($studentIndex + $attemptIndex) % $pool->count()];
                $second = $pool[($studentIndex + $attemptIndex + 1) % $pool->count()];
                $materialId = (int) ($first->material_id ?? $this->materialFor($materials, $aspect, $first->level));
                $at = now()->subDays($daysAgo)->setTime(9 + ($studentIndex % 6), 5 + ($attemptIndex * 11));
                Carbon::setTestNow($at);
                try {
                    $id = DB::table('practice_attempts')->insertGetId([
                        'student_id' => $studentId, 'class_id' => DB::table('students')->where('id', $studentId)->value('current_class_id'),
                        'material_id' => $materialId, 'material_title_snapshot' => DB::table('materials')->where('id', $materialId)->value('title'),
                        'aspect_code' => $aspect, 'level_snapshot' => $first->level, 'attempt_number' => $attemptIndex + 1,
                        'status' => 'in_progress', 'question_count' => 2, 'correct_count' => 0, 'started_at' => now()->subMinutes(8),
                        'created_at' => now()->subMinutes(8),
                    ]);
                    $set = collect([$first, $second])->unique('id')->values();
                    if ($set->count() < 2) $set = $pool->take(2)->values();
                    AttemptQuestions::Practice->snapshot($id, $set);
                    $correctTarget = min(2, max(0, round((($studentIndex * 13 + $attemptIndex * 17) % 101) / 50)));
                    foreach ($set as $position => $q) {
                        $options = collect($q->snapshot_options ?? DB::table('question_options')->where('question_id', $q->id)->orderBy('position')->get());
                        $choice = $position < $correctTarget
                            ? $options->firstWhere('is_correct', 1)?->option_text
                            : $options->first(fn ($option) => !$option->is_correct)?->option_text;
                        AttemptQuestions::Practice->saveChoice($id, $q->id, $choice);
                    }
                    $answers = DB::table('practice_attempt_answers')->where('practice_attempt_id', $id)->get();
                    $score = round($answers->avg('score'), 2);
                    DB::table('practice_attempts')->where('id', $id)->update([
                        'status' => 'completed', 'score' => $score, 'correct_count' => $answers->where('is_correct', true)->count(),
                        'finished_at' => now(), 'updated_at' => now(),
                    ]);
                    app(PracticeProgress::class)->apply(DB::table('practice_attempts')->find($id));
                } finally { Carbon::setTestNow(); }
            }
            $studentIndex++;
        }
    }

    private function assessmentSamples(int $teacher, array $studentsByClass, array $questions): void
    {
        $essay = collect($questions)->first(fn ($q) => $q->question_type === 'essay');
        abort_unless($essay, 503, 'Contoh soal esai belum tersedia.');
        $question = DB::table('questions')->find($essay->id);
        foreach ([['pending', now()->subHours(4)], ['reviewed', now()->subDays(4)]] as [$state, $time]) {
            Carbon::setTestNow($time);
            try {
                $studentId = $state === 'pending' ? $studentsByClass[1][1] : $studentsByClass[1][0];
                $materialId = (int) $essay->material_id;
                $id = DB::table('practice_attempts')->insertGetId([
                    'student_id' => $studentId, 'class_id' => DB::table('students')->where('id', $studentId)->value('current_class_id'),
                    'material_id' => $materialId, 'material_title_snapshot' => DB::table('materials')->where('id', $materialId)->value('title'),
                    'aspect_code' => $essay->aspect_code, 'level_snapshot' => $essay->level, 'attempt_number' => 1,
                    'status' => 'in_progress', 'question_count' => 1, 'correct_count' => 0,
                    'started_at' => now()->subMinutes(15), 'created_at' => now()->subMinutes(15),
                ]);
                AttemptQuestions::Practice->snapshot($id, collect([$question]));
                AttemptQuestions::Practice->saveChoice($id, $essay->id, 'Saya membaca buku cerita di rumah.');
                DB::table('practice_attempts')->where('id', $id)->update(['status' => 'waiting_teacher', 'finished_at' => now(), 'updated_at' => now()]);
                if ($state === 'reviewed') {
                    $answerId = DB::table('practice_attempt_answers')->where('practice_attempt_id', $id)->value('id');
                    $request = \Illuminate\Http\Request::create('/', 'PUT', ['nilai' => [[
                        'jawaban_id' => $answerId, 'skor' => 84,
                        'komentar' => 'Jawabanmu sudah menjelaskan kegiatan membaca. Coba tambahkan judul buku yang kamu baca.',
                    ]], 'terbitkan' => true]);
                    $request->setUserResolver(fn () => \App\Models\User::findOrFail($teacher));
                    app(EssayAssessmentController::class)->save($request, 'practice', $id);
                }
            } finally { Carbon::setTestNow(); }
        }
    }

    private function materialCompletions(array $studentsByClass, array $materials): void
    {
        $ids = array_values($materials);
        $index = 0;
        foreach ($studentsByClass as $studentIds) foreach ($studentIds as $studentId) {
            $count = $index === 0 ? 6 : 3 + (($index * 3) % 8);
            foreach (array_slice($ids, 0, $count) as $position => $materialId) DB::table('material_completions')->insert([
                'material_id' => $materialId, 'student_id' => $studentId, 'completed_at' => now()->subDays(max(1, 28 - ($position * 4))),
            ]);
            $index++;
        }
    }

    private function studioSamples(int $teacher): void
    {
        $items = [
            ['materi', ['tingkat'=>1,'aspek'=>'huruf','tema'=>'Mengenal bunyi huruf A'], [
                'judul'=>'Huruf A di Sekitar Kita','deskripsi'=>'Mengenali bentuk dan bunyi huruf A melalui kata yang dekat dengan anak.','tujuan'=>'Siswa dapat mengenali A besar dan a kecil serta bunyi /a/.','blok'=>[
                    ['jenis'=>'text','keterangan'=>'Pahami Dulu','teks'=>'Huruf A memiliki bentuk besar, sedangkan a adalah bentuk kecilnya. Keduanya melambangkan bunyi /a/.'],
                    ['jenis'=>'text','keterangan'=>'Lihat Contoh','teks'=>'Kata apel diawali huruf a. Perhatikan bentuk a di awal kata.'],
                    ['jenis'=>'text','keterangan'=>'Coba Sendiri','teks'=>'Temukan satu kata di rumah yang diawali huruf a.'],
                    ['jenis'=>'text','keterangan'=>'Rangkuman','teks'=>'A dan a adalah huruf yang sama dalam bentuk berbeda. Apel dimulai dengan a.'],
                ]]],
            ['materi', ['tingkat'=>1,'aspek'=>'suku_kata','tema'=>'Menyusun suku kata ba dan bi'], [
                'judul'=>'Merangkai Suku Kata ba dan bi','deskripsi'=>'Membaca ba dan bi lalu menemukannya pada kata sederhana.','tujuan'=>'Siswa dapat membaca suku kata ba dan bi serta mengenali kata yang memuatnya.','blok'=>[
                    ['jenis'=>'text','keterangan'=>'Pahami Dulu','teks'=>'Suku kata terbentuk saat bunyi huruf dirangkai. Huruf b bertemu a menjadi ba.'],
                    ['jenis'=>'text','keterangan'=>'Lihat Contoh','teks'=>'ba-ju membentuk kata baju. bi-bi membentuk kata bibi.'],
                    ['jenis'=>'text','keterangan'=>'Coba Sendiri','teks'=>'Baca ba, bi, lalu pilih kata yang diawali ba.'],
                    ['jenis'=>'text','keterangan'=>'Rangkuman','teks'=>'Bunyi b dan a dirangkai menjadi ba. Kata baju diawali ba.'],
                ]]],
            ['soal', ['tingkat'=>1,'aspek'=>'huruf','tema'=>'Huruf awal kata apel','tipe'=>'pilihan_ganda','jumlah'=>1], [
                'tipe'=>'pilihan_ganda','pertanyaan'=>'Huruf apa yang mengawali kata apel?','stimulus'=>'Bacalah kata apel dengan perlahan.','opsi_jawaban'=>['a','b','d'],'kunci_jawaban'=>'a']],
            ['soal', ['tingkat'=>1,'aspek'=>'kata','tema'=>'Kegunaan benda di kelas','tipe'=>'jawaban_singkat','jumlah'=>1], [
                'tipe'=>'jawaban_singkat','pertanyaan'=>'Benda apa yang digunakan untuk menulis?','stimulus'=>'Pikirkan benda yang digunakan saat belajar.','penilaian'=>['jawaban'=>['pensil'],'skor_maksimal'=>100]]],
        ];
        foreach ($items as [$kind, $parameters, $item]) DB::table('ai_draft_requests')->insert([
            'teacher_id'=>$teacher,'kind'=>$kind,'status'=>'succeeded',
            'parameters'=>json_encode($parameters,JSON_UNESCAPED_UNICODE|JSON_THROW_ON_ERROR),
            'result_payload'=>json_encode(['items'=>[$item],'usage'=>['input_tokens'=>0,'output_tokens'=>0,'total_tokens'=>0], 'source'=>'curated_demo_example'],JSON_UNESCAPED_UNICODE|JSON_THROW_ON_ERROR),
            'created_at'=>now(),'updated_at'=>now(),
        ]);
    }

    private function materialFor(array $materials, string $aspect, int $level): int
    {
        $id = $this->materialLookup[$aspect][$level] ?? null;
        if (!$id && isset($this->materialLookup[$aspect])) $id = reset($this->materialLookup[$aspect]);
        abort_unless($id, 503, 'Materi contoh untuk soal tidak tersedia.');
        return (int) $id;
    }

    private function audioAttachments(int $teacher): array
    {
        $ids = [];
        foreach (['a', 'b', 'm', 's'] as $letter) {
            $source = base_path('resources/demo/audio-letters/'.$letter.'.mp3');
            abort_unless(is_file($source), 503, 'Audio contoh belum tersedia.');
            $path = 'demo/audio-letters/'.$letter.'.mp3';
            $bytes = file_get_contents($source);
            abort_unless(is_string($bytes) && strlen($bytes) > 100, 503, 'Audio contoh tidak valid.');
            if (!Storage::disk('local')->exists($path)) abort_unless(Storage::disk('local')->put($path, $bytes), 503, 'Audio contoh belum dapat disiapkan.');
            $id = (string) Str::uuid();
            DB::table('learning_attachments')->insert([
                'id'=>$id,'teacher_id'=>$teacher,'path'=>$path,'name'=>'Bunyi huruf '.$letter.'.mp3','mime'=>'audio/mpeg','size'=>strlen($bytes),'created_at'=>now(),
            ]);
            $ids[$letter] = $id;
        }
        return $ids;
    }

    private function cloneAttachment(?string $id, int $teacher): ?string
    {
        if (!$id) return null;
        if (isset($this->attachmentMap[$id])) return $this->attachmentMap[$id];
        $source = DB::table('learning_attachments')->where('id', $id)->first();
        abort_unless($source && Storage::disk('local')->exists($source->path), 503, 'Media materi sumber belum tersedia.');
        $copyId = (string) Str::uuid();
        DB::table('learning_attachments')->insert([
            'id'=>$copyId,'teacher_id'=>$teacher,'path'=>$source->path,'name'=>$source->name,'mime'=>$source->mime,'size'=>$source->size,'created_at'=>now(),
        ]);
        return $this->attachmentMap[$id] = $copyId;
    }

    private function copyOptions(int $from, int $to)
    {
        $options = DB::table('question_options')->where('question_id', $from)->orderBy('position')->get();
        $rows = $options->map(fn ($option) => ['question_id'=>$to,'position'=>$option->position,'option_text'=>$option->option_text,
            'option_asset_key'=>$option->option_asset_key,'is_correct'=>$option->is_correct])->all();
        if ($rows) DB::table('question_options')->insert($rows);
        return collect($rows)->map(fn ($row) => (object) $row);
    }

    private function decode(mixed $value, array $fallback): array
    {
        if (is_array($value)) return $value;
        if (!is_string($value) || $value === '') return $fallback;
        try { $decoded = json_decode($value, true, 512, JSON_THROW_ON_ERROR); }
        catch (\JsonException) { return $fallback; }
        return is_array($decoded) ? $decoded : $fallback;
    }
}
