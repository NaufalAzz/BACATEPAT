<?php

namespace App\Http\Controllers;

use App\Services\DiagnosticPlacement;
use App\Services\PracticeProgress;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

class EssayAssessmentController
{
    private function owned(Request $r, string $kind)
    {
        abort_unless(in_array($kind, ['practice', 'diagnostic'], true), 404);
        return DB::table($kind.'_attempts as a')->join('classes as c', 'c.id', '=', 'a.class_id')
            ->where('c.teacher_id', $r->user()->id)->when($kind === 'practice', fn ($q) => $q->whereNull('a.assignment_id'))
            ->whereExists(fn ($q) => $q->selectRaw('1')->from($kind.'_attempt_answers as x')
                ->whereColumn('x.'.$kind.'_attempt_id', 'a.id')->where('x.question_type', 'essay'));
    }

    public function index(Request $r)
    {
        $rows = collect();
        foreach (['practice', 'diagnostic'] as $kind) {
            $items = $this->owned($r, $kind)->join('students as s', 's.id', '=', 'a.student_id')->join('users as u', 'u.id', '=', 's.user_id')
                ->where('a.status', 'waiting_teacher')->orderBy('a.finished_at')->limit(100)->get(['a.id', 'a.finished_at', 'u.name']);
            foreach ($items as $item) $item->kind = $kind;
            $rows = $rows->concat($items);
        }
        return ['data' => $rows->sortBy('finished_at')->values()];
    }

    public function show(Request $r, string $kind, int $id)
    {
        $attempt = $this->owned($r, $kind)->where('a.id', $id)->firstOrFail(['a.*']);
        $attempt->title = $kind === 'practice' ? ($attempt->material_title_snapshot ?? 'Latihan mandiri') : 'Tes diagnostik';
        $answers = DB::table($kind.'_attempt_answers')->where($kind.'_attempt_id', $id)->orderBy('id')->get();
        $recordings = DB::table('voice_recordings')->where($kind.'_attempt_id', $id)->pluck('id', 'question_id');
        foreach ($answers as $answer) {
            $answer->assessment_snapshot = json_decode($answer->assessment_snapshot ?? '{}');
            $answer->recording_id = $recordings[$answer->question_id] ?? null;
        }
        return ['data' => ['attempt' => $attempt, 'answers' => $answers]];
    }

    public function save(Request $r, string $kind, int $id)
    {
        $data = $r->validate(['nilai' => 'present|array|max:100', 'nilai.*.jawaban_id' => 'required|integer|distinct',
            'nilai.*.skor' => 'required|numeric|between:0,100', 'nilai.*.komentar' => 'required|string|max:4000', 'terbitkan' => 'required|boolean']);
        return DB::transaction(function () use ($r, $kind, $id, $data) {
            $this->owned($r, $kind)->where('a.id', $id)->firstOrFail();
            $attempt = DB::table($kind.'_attempts')->where('id', $id)->lockForUpdate()->firstOrFail();
            abort_unless(in_array($attempt->status, ['waiting_teacher', 'completed'], true), 409, 'Siswa belum menyelesaikan sesi.');
            $answers = DB::table($kind.'_attempt_answers')->where($kind.'_attempt_id', $id);
            foreach ($data['nilai'] as $grade) {
                $answer = (clone $answers)->where('id', $grade['jawaban_id'])->firstOrFail();
                abort_unless($answer->question_type === 'essay', 422, 'Penilaian ini hanya untuk esai.');
                abort_if($attempt->status === 'completed' && ((float) $answer->score !== (float) $grade['skor'] || $answer->teacher_feedback !== $grade['komentar']), 409, 'Penilaian sesi ini sudah diterbitkan.');
                (clone $answers)->where('id', $answer->id)->update(['score' => $grade['skor'], 'teacher_feedback' => $grade['komentar']]);
            }
            if ($data['terbitkan'] && $attempt->status !== 'completed') {
                $rows = $answers->get();
                abort_if($rows->contains(fn ($a) => $a->score === null), 422, 'Selesaikan penilaian esai dan rekaman terlebih dahulu.');
                $scores = $rows->groupBy('aspect_code')->map(fn ($items) => round($items->avg('score'), 2));
                $attempt->score = $kind === 'practice' ? round($rows->avg('score'), 2) : round($scores->avg(), 2);
                if ($kind === 'practice') app(PracticeProgress::class)->apply($attempt);
                else app(DiagnosticPlacement::class)->apply($attempt, $scores);
                DB::table($kind.'_attempts')->where('id', $id)->update(['status' => 'completed', $kind === 'practice' ? 'score' : 'overall_score' => $attempt->score]);
            }
            return ['success' => true];
        });
    }
}
