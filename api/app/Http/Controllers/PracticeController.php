<?php

namespace App\Http\Controllers;

use App\Services\AttemptQuestions;
use App\Services\PracticeProgress;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

class PracticeController
{
    private function student(Request $request)
    {
        return DB::table('students')->where('user_id', $request->user()->id)->where('status', 'aktif')->lockForUpdate()->firstOrFail();
    }

    public function available(Request $request)
    {
        $student = $this->student($request);
        $teacher = DB::table('classes')->where('id', $student->current_class_id)->value('teacher_id');
        $materials = DB::table('materials as m')->whereIn('m.id', app(\App\Services\MaterialLibrary::class)->accessible($student->id)->select('id'))
            ->whereExists(function ($q) use ($teacher, $student) {
                $q->selectRaw('1')->from('questions as q')->whereColumn('q.material_id', 'm.id')->whereColumn('q.aspect_code', 'm.aspect_code')
                    ->whereColumn('q.level', 'm.level')->where('q.teacher_id', $teacher)
                    ->where('q.review_status', 'approved')->whereIn('q.usage_scope', ['practice', 'both'])
                    ->when(! $student->parent_consent, fn ($query) => $query->where('q.question_type', '!=', 'oral_reading'));
            })->orderBy('m.title')->paginate(30, ['m.id as materi_id', 'm.title as judul', 'm.content as konten', 'm.aspect_code as aspek', 'm.level as tingkat']);

        return $materials;
    }

    public function start(Request $request)
    {
        $data = $request->validate([
            'materi_id' => 'required|integer',
            'jenis_soal' => 'sometimes|in:baca_lisan',
        ]);
        $oralReadingOnly = ($data['jenis_soal'] ?? null) === 'baca_lisan';

        return DB::transaction(function () use ($request, $data, $oralReadingOnly) {
            $student = $this->student($request);
            abort_if($oralReadingOnly && ! $student->parent_consent, 403, 'Persetujuan wali diperlukan untuk latihan baca lisan.');
            $teacher = DB::table('classes')->where('id', $student->current_class_id)->value('teacher_id');
            $material = app(\App\Services\MaterialLibrary::class)->accessible($student->id)->where('id', $data['materi_id'])->firstOrFail();
            $attempts = DB::table('practice_attempts')->where('student_id', $student->id)->where('material_id', $material->id);
            if (\Illuminate\Support\Facades\Schema::hasColumn('practice_attempts','assignment_id')) $attempts->whereNull('assignment_id');
            $runningQuery = (clone $attempts)->where('class_id', $student->current_class_id)->where('status', 'in_progress');
            if ($oralReadingOnly) {
                $runningQuery
                    ->whereExists(fn ($query) => $query->selectRaw('1')->from('practice_attempt_answers as oral_answers')
                        ->whereColumn('oral_answers.practice_attempt_id', 'practice_attempts.id')
                        ->where('oral_answers.question_type', 'oral_reading'))
                    ->whereNotExists(fn ($query) => $query->selectRaw('1')->from('practice_attempt_answers as other_answers')
                        ->whereColumn('other_answers.practice_attempt_id', 'practice_attempts.id')
                        ->where('other_answers.question_type', '!=', 'oral_reading'));
            } else {
                $runningQuery->where(function ($query) use ($teacher) {
                    $query->whereNotExists(fn ($answers) => $answers->selectRaw('1')->from('practice_attempt_answers as oral_answers')
                        ->whereColumn('oral_answers.practice_attempt_id', 'practice_attempts.id')
                        ->where('oral_answers.question_type', 'oral_reading'))
                        ->orWhereExists(fn ($answers) => $answers->selectRaw('1')->from('practice_attempt_answers as other_answers')
                            ->whereColumn('other_answers.practice_attempt_id', 'practice_attempts.id')
                            ->where('other_answers.question_type', '!=', 'oral_reading'))
                        ->orWhereNotExists(fn ($available) => $available->selectRaw('1')->from('questions as available_other_questions')
                            ->whereColumn('available_other_questions.material_id', 'practice_attempts.material_id')
                            ->whereColumn('available_other_questions.aspect_code', 'practice_attempts.aspect_code')
                            ->whereColumn('available_other_questions.level', 'practice_attempts.level_snapshot')
                            ->where('available_other_questions.teacher_id', $teacher)
                            ->where('available_other_questions.review_status', 'approved')
                            ->whereIn('available_other_questions.usage_scope', ['both', 'practice'])
                            ->where('available_other_questions.question_type', '!=', 'oral_reading'));
                });
                if (! $student->parent_consent) {
                    $runningQuery->whereNotExists(fn ($query) => $query->selectRaw('1')
                        ->from('practice_attempt_answers as oral_answers')
                        ->whereColumn('oral_answers.practice_attempt_id', 'practice_attempts.id')
                        ->where('oral_answers.question_type', 'oral_reading'));
                }
            }
            $running = $runningQuery->value('id');
            if ($running) {
                return ['data' => AttemptQuestions::Practice->present($running, (bool) $student->parent_consent)];
            }
            $questions = DB::table('questions')->where('teacher_id', $teacher)->where('material_id', $material->id)
                ->where('aspect_code', $material->aspect_code)->where('level', $material->level)->where('review_status', 'approved')
                ->whereIn('usage_scope', ['both', 'practice'])
                ->when($oralReadingOnly, fn ($query) => $query->where('question_type', 'oral_reading'))
                ->when(! $student->parent_consent, fn ($query) => $query->where('question_type', '!=', 'oral_reading'))
                ->orderBy('id')->get();
            abort_if($questions->isEmpty(), 422, 'Belum ada soal latihan yang disetujui.');
            $recommendation = DB::table('recommendations')->where('student_id', $student->id)->where('class_id', $student->current_class_id)
                ->where('material_id', $material->id)->where('status', 'active')->value('id');
            $id = DB::table('practice_attempts')->insertGetId(['student_id' => $student->id, 'class_id' => $student->current_class_id,
                'material_id' => $material->id, 'material_title_snapshot' => $material->title, 'aspect_code' => $material->aspect_code,
                'level_snapshot' => $material->level, 'recommendation_id' => $recommendation, 'attempt_number' => 1 + (int) $attempts->max('attempt_number'),
                'started_at' => now(), 'correct_count' => 0, 'question_count' => $questions->count()]);
            AttemptQuestions::Practice->snapshot($id, $questions);

            return response()->json(['data' => AttemptQuestions::Practice->present($id, (bool) $student->parent_consent)], 201);
        });
    }

    public function answer(Request $request, int $id)
    {
        $data = $request->validate(['soal_id' => 'required|integer', 'jawaban' => 'present|nullable|string|max:10000', 'versi' => 'sometimes|integer|min:0', 'draf' => 'sometimes|boolean']);

        return DB::transaction(function () use ($request, $id, $data) {
            $attempt = DB::table('practice_attempts')->where('student_id', $this->student($request)->id)->where('id', $id)->lockForUpdate()->firstOrFail();
            abort_unless($attempt->status === 'in_progress', 409);
            app(\App\Services\TeacherAssignments::class)->writable($attempt);
            $blank = trim($data['jawaban'] ?? '') === '';
            abort_if($blank && empty($attempt->assignment_id), 422, 'Jawaban wajib diisi.');
            if (!empty($attempt->assignment_id)) {
                $version = DB::table('practice_attempt_answers')->where('practice_attempt_id',$id)->where('question_id',$data['soal_id'])->value('response_version');
                abort_unless(isset($data['versi']) && $data['versi'] === $version,409,'Jawaban berubah di sesi lain. Muat ulang sebelum menyimpan.');
            }
            if ($blank) {
                $answer = DB::table('practice_attempt_answers')->where('practice_attempt_id', $id)->where('question_id', $data['soal_id'])->firstOrFail();
                abort_if($answer->question_type === 'oral_reading', 422, 'Rekaman tidak dapat dihapus melalui jawaban teks.');
                DB::table('practice_attempt_answers')->where('id', $answer->id)->update(['selected_answer' => null, 'response_text' => null, 'score' => null, 'is_correct' => null, 'answered_at' => null, 'response_version' => $version + 1]);
                $correct = false;
            } else $correct = AttemptQuestions::Practice->saveChoice($id, $data['soal_id'], $data['jawaban'], !empty($attempt->assignment_id) && ($data['draf'] ?? false));

            return ['success' => true, 'benar' => empty($attempt->assignment_id) ? $correct : null, 'terjawab' => DB::table('practice_attempt_answers')->where('practice_attempt_id',$id)->where('question_id',$data['soal_id'])->value('answered_at') !== null, 'versi' => \Illuminate\Support\Facades\Schema::hasColumn('practice_attempt_answers','response_version') ? DB::table('practice_attempt_answers')->where('practice_attempt_id',$id)->where('question_id',$data['soal_id'])->value('response_version') : 0];
        });
    }

    public function finish(Request $request, int $id)
    {
        return DB::transaction(function () use ($request, $id) {
            $attempt = DB::table('practice_attempts')->where('student_id', $this->student($request)->id)->where('id', $id)->lockForUpdate()->firstOrFail();
            abort_if($attempt->status === 'abandoned', 409);
            if (!empty($attempt->assignment_id)) return ['data'=>app(\App\Services\TeacherAssignments::class)->finish($attempt)];
            $answers = DB::table('practice_attempt_answers')->where('practice_attempt_id', $id)->get();
            abort_if($answers->isEmpty() || $answers->contains(fn ($a) => ! $a->answered_at), 422, 'Jawaban belum lengkap.');
            if ($attempt->status === 'in_progress') {
                $pending = $answers->contains(fn ($a) => $a->score === null);
                $attempt->score = $pending ? null : round($answers->avg('score'), 2);
                $attempt->status = $pending ? 'waiting_teacher' : 'completed';
                DB::table('practice_attempts')->where('id', $id)->update(['status' => $attempt->status, 'score' => $attempt->score, 'finished_at' => now(),
                    'correct_count' => $answers->where('is_correct', 1)->count()]);
                if (! $pending) {
                    app(PracticeProgress::class)->apply($attempt);
                }
            }

            return ['data' => ['hasil_id' => $id, 'status' => $attempt->status, 'skor' => $attempt->score]];
        });
    }
}
