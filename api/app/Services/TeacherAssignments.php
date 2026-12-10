<?php

namespace App\Services;

use Carbon\Carbon;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\Rule;

class TeacherAssignments
{
    public function visible(object $student)
    {
        return DB::table('assignments')->where('class_id', $student->current_class_id)
            ->whereIn('status', ['scheduled', 'active', 'closed', 'archived'])
            ->where(fn ($q) => $q->whereNull('publish_at')->orWhere('publish_at', '<=', now()))
            ->where(function ($q) use ($student) {
                $q->whereNotExists(fn ($s) => $s->selectRaw('1')->from('assignment_students')->whereColumn('assignment_id', 'assignments.id'))
                    ->orWhereExists(fn ($s) => $s->selectRaw('1')->from('assignment_students')->whereColumn('assignment_id', 'assignments.id')->where('student_id', $student->id));
            });
    }

    public function save(Request $request, ?int $id): int
    {
        $data = $request->validate([
            'judul' => 'required|string|max:150', 'instruksi' => 'nullable|string|max:10000',
            'kelas_id' => ['required', 'integer', Rule::exists('classes', 'id')->where('teacher_id', $request->user()->id)],
            'materi_id' => ['nullable', 'integer', Rule::exists('materials', 'id')->where('teacher_id', $request->user()->id)],
            'siswa' => 'present|array|max:500', 'siswa.*' => 'integer|distinct',
            'soal' => 'required|array|min:1|max:100', 'soal.*.id' => 'required|integer|distinct', 'soal.*.poin' => 'required|numeric|min:0.01|max:1000',
            'terbit_pada' => 'nullable|date_format:Y-m-d\TH:i:sP', 'tenggat' => 'nullable|date_format:Y-m-d\TH:i:sP',
            'durasi_menit' => 'nullable|integer|between:1,600', 'batas_percobaan' => 'required|integer|between:1,20',
            'izinkan_terlambat' => 'required|boolean', 'acak_soal' => 'required|boolean',
            'tampilkan_hasil' => 'required|in:published,after_deadline', 'status' => 'required|in:draft,scheduled,active',
        ]);
        $publish = empty($data['terbit_pada']) ? null : Carbon::parse($data['terbit_pada'])->utc();
        $deadline = empty($data['tenggat']) ? null : Carbon::parse($data['tenggat'])->utc();
        abort_if($data['tampilkan_hasil'] === 'after_deadline' && !$deadline, 422, 'Tentukan tenggat untuk penerbitan hasil setelah tenggat.');
        abort_if($publish && $deadline && $deadline->lte($publish), 422, 'Tenggat harus setelah waktu terbit.');
        abort_if($data['status'] === 'scheduled' && (!$publish || !$publish->isFuture()), 422, 'Pilih waktu terbit yang akan datang.');
        abort_if($data['status'] === 'active' && $publish?->isFuture(), 422, 'Gunakan status terjadwal untuk waktu terbit mendatang.');
        abort_unless(DB::table('students')->where('current_class_id', $data['kelas_id'])->where('status', 'aktif')->whereIn('id', $data['siswa'])->count() === count($data['siswa']), 422, 'Siswa harus aktif dan berada di kelas tujuan.');
        return DB::transaction(function () use ($request, $id, $data, $publish, $deadline) {
            if ($id) {
                $current = DB::table('assignments')->where('teacher_id', $request->user()->id)->where('id', $id)->lockForUpdate()->firstOrFail();
                abort_unless($current->status === 'draft', 409, 'Isi tugas yang sudah diterbitkan dilindungi. Buat tugas baru untuk soal berbeda.');
            }
            $questions = DB::table('questions')->where('teacher_id', $request->user()->id)->where('review_status', 'approved')
                ->whereIn('usage_scope', ['practice', 'both'])->whereIn('id', array_column($data['soal'], 'id'))->lockForUpdate()->get()->keyBy('id');
            abort_unless($questions->count() === count($data['soal']), 422, 'Gunakan soal latihan yang sudah disetujui dan dimiliki guru.');
            $values = ['teacher_id' => $request->user()->id, 'class_id' => $data['kelas_id'], 'material_id' => $data['materi_id'] ?? null,
                'title' => $data['judul'], 'instructions' => $data['instruksi'] ?? null, 'status' => $data['status'], 'publish_at' => $publish,
                'deadline_at' => $deadline, 'duration_minutes' => $data['durasi_menit'] ?? null, 'attempt_limit' => $data['batas_percobaan'],
                'allow_late' => $data['izinkan_terlambat'], 'randomize' => $data['acak_soal'], 'result_visibility' => $data['tampilkan_hasil'], 'updated_at' => now()];
            if ($id) DB::table('assignments')->where('id', $id)->update($values);
            else $id = DB::table('assignments')->insertGetId($values + ['created_at' => now()]);
            DB::table('assignment_students')->where('assignment_id', $id)->delete();
            foreach ($data['siswa'] as $student) DB::table('assignment_students')->insert(['assignment_id' => $id, 'student_id' => $student]);
            DB::table('assignment_questions')->where('assignment_id', $id)->delete();
            foreach ($data['soal'] as $i => $item) {
                $q = clone $questions[$item['id']];
                $q->snapshot_options = DB::table('question_options')->where('question_id', $q->id)->orderBy('position')->get();
                $rules = json_decode($q->assessment ?? '{}', true);$rules['_assignment_points'] = (float) $item['poin'];$q->assessment = json_encode($rules);
                DB::table('assignment_questions')->insert(['assignment_id' => $id, 'question_id' => $q->id, 'position' => $i + 1,
                    'points' => $item['poin'], 'snapshot' => json_encode($q, JSON_UNESCAPED_UNICODE)]);
            }
            return $id;
        });
    }

    public function start(object $student, int $id): array
    {
        return DB::transaction(function () use ($student, $id) {
            $student = DB::table('students')->where('id', $student->id)->where('status', 'aktif')->lockForUpdate()->firstOrFail();
            $task = $this->visible($student)->where('id', $id)->lockForUpdate()->firstOrFail();
            $this->available($task);
            $attempts = DB::table('practice_attempts')->where('assignment_id', $id)->where('student_id', $student->id);
            $running = (clone $attempts)->where('status', 'in_progress')->first();
            if ($running) return $this->snapshot($running, $student);
            abort_if($attempts->count() >= $task->attempt_limit, 409, 'Batas percobaan tugas sudah tercapai.');
            $questions = DB::table('assignment_questions')->where('assignment_id', $id)->orderBy('position')->get()
                ->map(fn ($row) => json_decode($row->snapshot));
            abort_if($questions->isEmpty(), 409, 'Tugas belum memiliki soal.');
            if ($task->randomize) $questions = $questions->shuffle();
            $expires = $task->duration_minutes ? now()->addMinutes($task->duration_minutes) : null;
            if ($task->deadline_at && !$task->allow_late && (!$expires || $expires->gt($task->deadline_at))) $expires = Carbon::parse($task->deadline_at);
            $first = $questions->first();
            $attemptId = DB::table('practice_attempts')->insertGetId(['student_id' => $student->id, 'class_id' => $task->class_id,
                'assignment_id' => $id, 'material_id' => $task->material_id, 'material_title_snapshot' => $task->title,
                'aspect_code' => $first->aspect_code, 'level_snapshot' => $first->level, 'attempt_number' => 1 + $attempts->count(),
                'started_at' => now(), 'expires_at' => $expires, 'question_count' => $questions->count(), 'correct_count' => 0]);
            AttemptQuestions::Practice->snapshot($attemptId, $questions);
            return $this->snapshot(DB::table('practice_attempts')->find($attemptId), $student);
        });
    }

    public function snapshot(object $attempt, object $student): array
    {
        return AttemptQuestions::Practice->present($attempt->id, (bool) $student->parent_consent) + [
            'tugas_id' => $attempt->assignment_id, 'batas_waktu' => $attempt->expires_at ? Carbon::parse($attempt->expires_at)->toIso8601String() : null,
            'waktu_server' => now()->toIso8601String(), 'status' => $attempt->status,
        ];
    }

    private function available(object $task): void
    {
        abort_unless(in_array($task->status, ['active', 'scheduled'], true), 409, 'Tugas sudah ditutup.');
        abort_if($task->publish_at && Carbon::parse($task->publish_at)->isFuture(), 403, 'Tugas belum tersedia.');
        abort_if($task->deadline_at && Carbon::parse($task->deadline_at)->isPast() && !$task->allow_late, 409, 'Tenggat tugas telah berakhir.');
    }

    public function writable(object $attempt): void
    {
        if (empty($attempt->assignment_id)) return;
        $student = DB::table('students')->where('id', $attempt->student_id)->where('status', 'aktif')->firstOrFail();
        $task = $this->visible($student)->where('id', $attempt->assignment_id)->firstOrFail();
        $this->available($task);
        abort_if($attempt->expires_at && Carbon::parse($attempt->expires_at)->lte(now()), 409, 'Waktu pengerjaan berakhir. Kirim jawaban yang telah tersimpan.');
    }

    public function finish(object $attempt): array
    {
        if ($attempt->status !== 'in_progress') return ['hasil_id' => $attempt->id, 'status' => $attempt->status, 'skor' => $attempt->score];
        $student = DB::table('students')->where('id', $attempt->student_id)->where('status', 'aktif')->firstOrFail();
        $task = $this->visible($student)->where('id', $attempt->assignment_id)->firstOrFail();
        $expired = ($attempt->expires_at && Carbon::parse($attempt->expires_at)->lte(now()))
            || ($task->deadline_at && Carbon::parse($task->deadline_at)->lte(now())) || in_array($task->status, ['closed', 'archived'], true);
        $answers = DB::table('practice_attempt_answers')->where('practice_attempt_id', $attempt->id);
        abort_if(!$expired && (clone $answers)->whereNull('answered_at')->exists(), 422, 'Lengkapi seluruh jawaban sebelum mengumpulkan.');
        (clone $answers)->whereNull('answered_at')->update(['score' => 0, 'is_correct' => false, 'answered_at' => now()]);
        DB::table('practice_attempts')->where('id', $attempt->id)->update(['status' => 'waiting_teacher', 'finished_at' => now(),
            'is_late' => $task->deadline_at && now()->gt($task->deadline_at), 'score' => null,
            'correct_count' => (clone $answers)->where('is_correct', true)->count()]);
        return ['hasil_id' => $attempt->id, 'status' => 'waiting_teacher', 'skor' => null];
    }

    public function publish(object $attempt): void
    {
        DB::table('students')->where('id', $attempt->student_id)->lockForUpdate()->firstOrFail();
        $task = DB::table('assignments')->find($attempt->assignment_id);
        abort_if($task->result_visibility === 'after_deadline' && (!$task->deadline_at || Carbon::parse($task->deadline_at)->isFuture()), 422, 'Hasil dapat diterbitkan setelah tenggat.');
        $answers = DB::table('practice_attempt_answers')->where('practice_attempt_id', $attempt->id)->get();
        abort_if(!in_array($attempt->status, ['waiting_teacher', 'completed'], true) || $answers->isEmpty() || $answers->contains(fn ($a) => $a->score === null), 422, 'Selesaikan seluruh penilaian sebelum menerbitkan hasil.');
        $weighted = function ($rows) {
            $points = 0;$earned = 0;
            foreach ($rows as $a) {$weight = (float) (json_decode($a->assessment_snapshot ?? '{}', true)['_assignment_points'] ?? 1);$points += $weight;$earned += $weight * $a->score;}
            return round($earned / $points, 2);
        };
        DB::table('practice_attempts')->where('id', $attempt->id)->update(['status' => 'completed', 'score' => $weighted($answers), 'assessment_published_at' => now()]);
        $latest = DB::table('practice_attempts')->where('assignment_id',$attempt->assignment_id)->where('student_id',$attempt->student_id)->whereNotNull('assessment_published_at')->max('id');
        if ($latest > $attempt->id) return;
        foreach ($answers->groupBy('aspect_code') as $aspect => $rows) {
            $score = $weighted($rows);
            $related = DB::table('practice_attempts')->where('student_id', $attempt->student_id)->where('assignment_id', $attempt->assignment_id)->pluck('id');
            $existing = DB::table('mastery_history')->whereIn('practice_attempt_id', $related)->where('aspect_code', $aspect)->lockForUpdate()->first();
            $values = ['student_id' => $attempt->student_id, 'class_id' => $attempt->class_id, 'aspect_code' => $aspect, 'observed_level' => $rows->max('level_snapshot'),
                'score' => $score, 'mastery_status' => $score < 60 ? 'not_mastered' : 'practicing', 'source_type' => 'practice', 'practice_attempt_id' => $attempt->id,
                'needs_teacher_support' => $score < 60, 'reason' => 'Hasil tugas guru: '.$attempt->material_title_snapshot, 'recorded_at' => now()];
            if ($existing) DB::table('mastery_history')->where('id', $existing->id)->update($values);
            else DB::table('mastery_history')->insert($values);
        }
    }
}
