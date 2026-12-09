<?php

namespace App\Services;

use Illuminate\Support\Collection;
use Illuminate\Support\Facades\DB;

enum AttemptQuestions: string
{
    case Diagnostic = 'diagnostic';
    case Practice = 'practice';

    public function snapshot(int $id, Collection $questions): void
    {
        foreach ($questions as $q) {
            $options = DB::table('question_options')->where('question_id', $q->id)->orderBy('position')->get();
            $answer = DB::table($this->value.'_attempt_answers')->insertGetId([
                $this->value.'_attempt_id' => $id, 'question_id' => $q->id, 'aspect_code' => $q->aspect_code,
                'level_snapshot' => $q->level, 'question_type' => $q->question_type, 'prompt_snapshot' => $q->prompt,
                'stimulus_text_snapshot' => $q->stimulus_text, 'stimulus_asset_key_snapshot' => $q->stimulus_asset_key,
                ...(property_exists($q, 'assessment') ? ['assessment_snapshot' => $q->assessment] : []),
                'target_text_snapshot' => $q->target_text, 'correct_answer_snapshot' => $options->firstWhere('is_correct', 1)?->option_text,
            ]);
            foreach ($options as $option) {
                DB::table($this->value.'_answer_options')->insert([$this->value.'_answer_id' => $answer,
                    'position' => $option->position, 'option_text_snapshot' => $option->option_text,
                    'option_asset_key_snapshot' => $option->option_asset_key, 'is_correct_snapshot' => $option->is_correct]);
            }
        }
    }

    public function saveChoice(int $id, int $questionId, string $choice): bool
    {
        $row = DB::table($this->value.'_attempt_answers')->where($this->value.'_attempt_id', $id)->where('question_id', $questionId)->firstOrFail();
        abort_if($row->question_type === 'oral_reading', 422, 'Jawaban lisan membutuhkan rekaman.');
        $rules = json_decode($row->assessment_snapshot ?? '{}', true);
        $response = in_array($row->question_type, ['matching', 'word_arrangement'], true) ? json_decode($choice, true) : $choice;
        abort_unless(is_string($response) || is_array($response), 422, 'Format jawaban tidak valid.');
        if (in_array($row->question_type, ['multiple_choice', 'audio_comprehension', 'true_false'], true)) {
            abort_unless(DB::table($this->value.'_answer_options')->where($this->value.'_answer_id', $row->id)->where('option_text_snapshot',$choice)->exists(),422,'Pilihan tidak tersedia.');
        }
        $score = QuestionAssessment::score($row->question_type, $rules, $response, $row->correct_answer_snapshot);
        $values = ['selected_answer' => mb_substr($choice,0,500), 'score' => $score, 'is_correct' => $score === null ? null : $score === 100.0, 'answered_at' => now()];
        if (property_exists($row,'response_text')) $values['response_text'] = $choice;
        DB::table($this->value.'_attempt_answers')->where('id', $row->id)->update($values);
        return $score === 100.0;
    }

    public function present(int $id, bool $audioAllowed): array
    {
        $answers = DB::table($this->value.'_attempt_answers')->where($this->value.'_attempt_id', $id)->orderBy('id')
            ->get(['id', 'question_id as soal_id', 'aspect_code as aspek', 'level_snapshot as tingkat', 'prompt_snapshot as pertanyaan', 'target_text_snapshot as teks_target', 'stimulus_text_snapshot as stimulus', 'stimulus_asset_key_snapshot as stimulus_asset_key', 'question_type as tipe', 'selected_answer as jawaban', 'answered_at']);
        $options = DB::table($this->value.'_answer_options')->whereIn($this->value.'_answer_id', $answers->pluck('id'))
            ->orderBy('position')->get([$this->value.'_answer_id', 'option_text_snapshot'])->groupBy($this->value.'_answer_id');
        foreach ($answers as $answer) {
            $stored = DB::table($this->value.'_attempt_answers')->where('id',$answer->id)->first();
            $answer->penilaian = QuestionAssessment::publicRules(json_decode($stored->assessment_snapshot ?? '{}',true),$answer->tipe);
            $answer->jawaban = $stored->response_text ?? $answer->jawaban;
            $answer->versi = $stored->response_version ?? 0;
            $answer->terkirim = $answer->answered_at !== null;
            unset($answer->answered_at);
            $answer->opsi = $options->get($answer->id, collect())->pluck('option_text_snapshot');
        }

        return ['hasil_id' => $id, 'izin_rekaman' => $audioAllowed, 'soal' => $answers];
    }
}
