<?php

use App\Services\StudentQuestionText;
use Illuminate\Contracts\Console\Kernel;
use Illuminate\Support\Facades\DB;

require __DIR__.'/../vendor/autoload.php';
$app = require __DIR__.'/../bootstrap/app.php';
$app->make(Kernel::class)->bootstrap();

$questions = DB::table('questions')->get(['id', 'question_type', 'review_status', 'stimulus_text', 'hint']);
$keys = DB::table('question_options')->whereIn('question_id', $questions->pluck('id'))
    ->where('is_correct', true)->get(['question_id', 'option_text'])->groupBy('question_id');
$types = [];
$redacted = 0;
$approved = 0;
foreach ($questions as $question) {
    $types[$question->question_type] = ($types[$question->question_type] ?? 0) + 1;
    if ($question->review_status === 'approved') $approved++;
    $visible = StudentQuestionText::stimulus($question->stimulus_text, $question->question_type);
    if ($visible !== $question->stimulus_text) $redacted++;
    $answers = $keys->get($question->id, collect())->pluck('option_text')->all();
    $hint = StudentQuestionText::hint($question->hint, $answers);
    if ($hint !== null && $answers) {
        foreach ($answers as $answer) {
            if (mb_strlen($answer) > 2 && preg_match('/(?<![\pL\pN])'.preg_quote($answer, '/').'(?![\pL\pN])/iu', $hint)) {
                throw new RuntimeException("Answer leaked in hint for question $question->id");
            }
        }
    }
}
ksort($types);
echo 'Questions: '.count($questions).'; approved: '.$approved.'; types: '.json_encode($types).'; hidden audio transcripts: '.$redacted."\n";
