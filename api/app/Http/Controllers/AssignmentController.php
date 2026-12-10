<?php
namespace App\Http\Controllers;

use App\Services\TeacherAssignments;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

class AssignmentController
{
    private function student(Request $r) { return DB::table('students')->where('user_id', $r->user()->id)->where('status', 'aktif')->firstOrFail(); }
    private function owned(Request $r) { return DB::table('assignments')->where('teacher_id', $r->user()->id); }

    public function index(Request $r, TeacherAssignments $service)
    {
        $teacher = $r->user()->role === 'guru';$student = $teacher ? null : $this->student($r);
        $query = $teacher ? $this->owned($r) : $service->visible($student);
        $upcoming = !$teacher && $r->boolean('upcoming');
        if ($upcoming) {
            $query->whereIn('status', ['active', 'scheduled'])->where(fn ($q) => $q->whereNull('deadline_at')->orWhere('deadline_at', '>=', now()))
                ->whereNotExists(fn ($q) => $q->selectRaw('1')->from('practice_attempts as p')->whereColumn('p.assignment_id', 'assignments.id')
                    ->where('p.student_id', $student->id)->whereIn('p.status', ['waiting_teacher', 'completed']))
                ->orderByRaw('deadline_at IS NULL')->orderBy('deadline_at');
        }
        $rows = $query->orderByDesc('id')->paginate($upcoming ? 3 : 30);
        foreach ($rows as $row) {
            $row->question_count = DB::table('assignment_questions')->where('assignment_id', $row->id)->count();
            $row->teacher_name = DB::table('users')->where('id', $row->teacher_id)->value('name');
            if (!$teacher) {
                $attempts = DB::table('practice_attempts')->where('assignment_id', $row->id)->where('student_id', $student->id);
                $row->used_attempts = $attempts->count();
                $row->latest_attempt = $attempts->orderByDesc('id')->first(['id', 'status', 'score', 'started_at', 'finished_at', 'is_late', 'expires_at']);
            }
        }
        return $rows;
    }

    public function show(Request $r, int $id, TeacherAssignments $service)
    {
        $teacher = $r->user()->role === 'guru';
        $task = ($teacher ? $this->owned($r) : $service->visible($this->student($r)))->where('id', $id)->firstOrFail();
        if ($teacher) {
            $task->siswa = DB::table('assignment_students')->where('assignment_id', $id)->pluck('student_id');
            $task->soal = DB::table('assignment_questions')->where('assignment_id', $id)->orderBy('position')->get();
            foreach ($task->soal as $q) $q->snapshot = json_decode($q->snapshot);
        } else {
            $task->question_count = DB::table('assignment_questions')->where('assignment_id', $id)->count();
            $task->latest_attempt = DB::table('practice_attempts')->where('assignment_id', $id)
                ->where('student_id', $this->student($r)->id)->orderByDesc('id')->first(['id', 'status']);
        }
        return ['data' => $task];
    }

    public function save(Request $r, TeacherAssignments $service, ?int $id = null)
    {
        $saved = $service->save($r, $id);
        return response()->json(['data' => ['id' => $saved]], $id ? 200 : 201);
    }

    public function status(Request $r, int $id)
    {
        $data = $r->validate(['status' => 'required|in:closed,archived']);
        return DB::transaction(function () use ($r, $id, $data) {
            $task = $this->owned($r)->where('id', $id)->lockForUpdate()->firstOrFail();
            abort_if($task->status === 'draft', 409, 'Tugas draf belum diterbitkan.');
            DB::table('assignments')->where('id', $id)->update(['status' => $data['status'], 'updated_at' => now()]);
            return ['success' => true];
        });
    }

    public function start(Request $r, int $id, TeacherAssignments $service)
    {
        return ['data' => $service->start($this->student($r), $id)];
    }

    public function submissions(Request $r, int $id)
    {
        $task = $this->owned($r)->where('id', $id)->firstOrFail();
        $selected = DB::table('assignment_students')->where('assignment_id', $id)->pluck('student_id');
        $students = DB::table('students as s')->join('users as u', 'u.id', '=', 's.user_id')
            ->where(function ($q) use ($task, $selected, $id) {
                $q->where(fn ($q) => $q->where('s.current_class_id', $task->class_id)->where('s.status', 'aktif')->when($selected->isNotEmpty(), fn ($q) => $q->whereIn('s.id', $selected)))
                    ->orWhereExists(fn ($q) => $q->selectRaw('1')->from('practice_attempts as p')->whereColumn('p.student_id', 's.id')->where('p.assignment_id', $id));
            })
            ->orderBy('u.name')->get(['s.id', 'u.name']);
        $attempts = DB::table('practice_attempts')->where('assignment_id', $id)->orderByDesc('id')->get()->groupBy('student_id');
        foreach ($students as $student) $student->attempts = $attempts->get($student->id, collect());
        return ['data' => $students];
    }

    public function assessment(Request $r, int $id)
    {
        $attempt = DB::table('practice_attempts as p')->join('assignments as t', 't.id', '=', 'p.assignment_id')
            ->where('p.id', $id)->where('t.teacher_id', $r->user()->id)->firstOrFail(['p.*', 't.title']);
        $answers = DB::table('practice_attempt_answers')->where('practice_attempt_id', $id)->orderBy('id')->get();
        $recordings = DB::table('voice_recordings')->where('practice_attempt_id', $id)->pluck('id', 'question_id');
        foreach ($answers as $answer) {$answer->assessment_snapshot = json_decode($answer->assessment_snapshot ?? '{}');$answer->recording_id = $recordings[$answer->question_id] ?? null;}
        return ['data' => ['attempt' => $attempt, 'answers' => $answers]];
    }

    public function grade(Request $r, int $id, TeacherAssignments $service)
    {
        $data = $r->validate(['nilai' => 'present|array|max:100', 'nilai.*.jawaban_id' => 'required|integer|distinct',
            'nilai.*.skor' => 'required|numeric|between:0,100', 'nilai.*.komentar' => 'required|string|max:4000', 'terbitkan' => 'required|boolean']);
        return DB::transaction(function () use ($r, $id, $data, $service) {
            $attempt = DB::table('practice_attempts')->where('id', $id)->lockForUpdate()->firstOrFail();
            $this->owned($r)->where('id', $attempt->assignment_id)->firstOrFail();
            abort_unless(in_array($attempt->status, ['waiting_teacher', 'completed'], true), 409, 'Siswa belum mengumpulkan tugas.');
            foreach ($data['nilai'] as $grade) {
                $answer = DB::table('practice_attempt_answers')->where('practice_attempt_id', $id)->where('id', $grade['jawaban_id'])->firstOrFail();
                abort_unless($answer->question_type === 'essay', 422, 'Gunakan halaman evaluasi rekaman untuk baca lisan. Soal objektif dinilai otomatis.');
                DB::table('practice_attempt_answers')->where('id', $answer->id)->update(['score' => $grade['skor'], 'teacher_feedback' => $grade['komentar']]);
            }
            if ($data['terbitkan']) $service->publish($attempt);
            elseif ($data['nilai']) DB::table('practice_attempts')->where('id', $id)->update(['status' => 'waiting_teacher', 'score' => null, 'assessment_published_at' => null]);
            return ['success' => true];
        });
    }

    public function result(Request $r, int $id)
    {
        $attempt = DB::table('practice_attempts')->where('id', $id)->where('student_id', $this->student($r)->id)->whereNotNull('assignment_id')->firstOrFail();
        $published = $attempt->assessment_published_at !== null;
        $answers = DB::table('practice_attempt_answers')->where('practice_attempt_id', $id)->orderBy('id')->get(['question_id', 'prompt_snapshot', 'response_text', 'selected_answer', 'score', 'teacher_feedback']);
        if (!$published) foreach ($answers as $answer) {$answer->score = null;$answer->teacher_feedback = null;}
        return ['data' => ['id' => $id, 'status' => $attempt->status, 'skor' => $published ? $attempt->score : null, 'jawaban' => $answers]];
    }
}
