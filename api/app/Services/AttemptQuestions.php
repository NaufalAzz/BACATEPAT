<?php

namespace App\Services;

use Illuminate\Support\Collection;
use Illuminate\Support\Facades\DB;

enum AttemptQuestions: string
{
    case Diagnostic = 'diagnostic';
    case Practice = 'practice';

    public function snapshot(int $id, Collection $questions): array
    {
        if ($questions->isEmpty()) return [];

        $attemptKey = $this->value.'_attempt_id';
        $rows = [];
        $optionRows = [];
        foreach ($questions as $q) {
            $options = property_exists($q, 'snapshot_options') ? collect($q->snapshot_options) : DB::table('question_options')->where('question_id', $q->id)->orderBy('position')->get();
            $rows[] = [
                $attemptKey => $id, 'question_id' => $q->id, 'aspect_code' => $q->aspect_code,
                'level_snapshot' => $q->level, 'question_type' => $q->question_type, 'prompt_snapshot' => $q->prompt,
                'stimulus_text_snapshot' => $q->stimulus_text, 'stimulus_asset_key_snapshot' => $q->stimulus_asset_key,
                ...(property_exists($q, 'assessment') ? ['assessment_snapshot' => $q->assessment] : []),
                'target_text_snapshot' => $q->target_text, 'correct_answer_snapshot' => $options->firstWhere('is_correct', 1)?->option_text,
            ];
            foreach ($options as $option) $optionRows[(string) $q->id][] = [
                'position' => $option->position, 'option_text_snapshot' => $option->option_text,
                'option_asset_key_snapshot' => $option->option_asset_key, 'is_correct_snapshot' => $option->is_correct];
        }

        $answersTable = $this->value.'_attempt_answers';
        DB::table($answersTable)->insert($rows);
        $answerIds = DB::table($answersTable)->where($attemptKey, $id)
            ->whereIn('question_id', $questions->pluck('id'))->pluck('id', 'question_id');
        abort_unless($answerIds->count() === $questions->count(), 500, 'Snapshot soal tidak lengkap.');

        $optionTable = $this->value.'_answer_options';
        $snapshotRows = [];
        foreach ($optionRows as $questionId => $options) {
            $answerId = $answerIds->get($questionId);
            foreach ($options as $option) $snapshotRows[] = [$this->value.'_answer_id' => $answerId] + $option;
        }
        if ($snapshotRows) DB::table($optionTable)->insert($snapshotRows);

        return $answerIds->all();
    }

    public function saveChoice(int $id, int $questionId, string $choice, bool $draft = false): bool
    {
        $row = DB::table($this->value.'_attempt_answers')->where($this->value.'_attempt_id', $id)->where('question_id', $questionId)->firstOrFail();
        abort_if($row->question_type === 'oral_reading', 422, 'Jawaban lisan membutuhkan rekaman.');
        $rules = json_decode($row->assessment_snapshot ?? '{}', true);
        $complete = true;
        $response = in_array($row->question_type, ['matching', 'word_arrangement'], true) ? json_decode($choice, true) : $choice;
        abort_unless(is_string($response) || is_array($response), 422, 'Format jawaban tidak valid.');
        if (in_array($row->question_type, ['matching', 'word_arrangement'], true)) {
            abort_unless(is_array($response) && ($draft || count($response) > 0) && count($response) <= 100, 422, 'Format jawaban tidak valid.');
            foreach ($response as $value) abort_unless(is_string($value) && mb_strlen($value) <= 500, 422, 'Isi jawaban tidak valid.');
            if ($row->question_type === 'word_arrangement') {
                abort_unless(array_is_list($response), 422, 'Susunan kata harus berupa daftar.');
                $expected = preg_split('/\s+/u', trim($rules['jawaban'][0] ?? ''));
                $submitted = $response;
                sort($expected, SORT_STRING);
                sort($submitted, SORT_STRING);
                $complete = $submitted === $expected;
                $remaining = $expected;
                foreach ($submitted as $word) {
                    $position = array_search($word, $remaining, true);
                    abort_if($position === false, 422, 'Kata tidak tersedia atau digunakan terlalu banyak.');
                    unset($remaining[$position]);
                }
                abort_unless($complete || $draft, 422, 'Gunakan seluruh kata yang tersedia, masing-masing sesuai jumlahnya.');
            } else {
                $keys = array_column($rules['pasangan'] ?? [], 'kiri');
                $values = array_column($rules['pasangan'] ?? [], 'kanan');
                $complete = count($response) === count($keys);
                abort_unless(($complete || $draft) && !array_diff(array_keys($response), $keys)
                    && !array_diff($response, $values) && count(array_unique($response)) === count($response), 422, 'Lengkapi setiap pasangan dengan pilihan yang tersedia.');
            }
        }
        if (in_array($row->question_type, ['multiple_choice', 'audio_comprehension', 'true_false'], true)) {
            abort_unless(DB::table($this->value.'_answer_options')->where($this->value.'_answer_id', $row->id)->where('option_text_snapshot',$choice)->exists(),422,'Pilihan tidak tersedia.');
        }
        $score = $complete ? QuestionAssessment::score($row->question_type, $rules, $response, $row->correct_answer_snapshot) : null;
        $values = ['selected_answer' => mb_substr($choice,0,500), 'score' => $score, 'is_correct' => $score === null ? null : $score === 100.0, 'answered_at' => $complete ? now() : null];
        if (property_exists($row,'response_text')) {
            $values['response_text'] = $choice;
            $values['response_version'] = ($row->response_version ?? 0) + 1;
        }
        DB::table($this->value.'_attempt_answers')->where('id', $row->id)->update($values);
        return $score === 100.0;
    }

    public function present(int $id, bool $audioAllowed): array
    {
        $answers = DB::table($this->value.'_attempt_answers')->where($this->value.'_attempt_id', $id)->orderBy('id')
            ->get(['id', 'question_id as soal_id', 'aspect_code as aspek', 'level_snapshot as tingkat', 'prompt_snapshot as pertanyaan', 'target_text_snapshot as teks_target', 'stimulus_text_snapshot as stimulus', 'stimulus_asset_key_snapshot as stimulus_asset_key', 'question_type as tipe', 'selected_answer as jawaban', 'answered_at']);
        $options = DB::table($this->value.'_answer_options')->whereIn($this->value.'_answer_id', $answers->pluck('id'))
            ->orderBy('position')->get([$this->value.'_answer_id', 'option_text_snapshot'])->groupBy($this->value.'_answer_id');
        $snapshots = DB::table($this->value.'_attempt_answers')->where($this->value.'_attempt_id', $id)->get()->keyBy('id');
        foreach ($answers as $answer) {
            $stored = $snapshots->get($answer->id);
            $answer->stimulus = StudentQuestionText::stimulus($answer->stimulus, $answer->tipe);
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
