<?php

require __DIR__.'/../vendor/autoload.php';

use App\Services\StudentQuestionText;

$check = static function (bool $condition): void {
    if (! $condition) throw new RuntimeException('Student question text assertion failed.');
};

foreach (['b', 'm', 'i', 's', 'p'] as $letter) {
    $text = StudentQuestionText::stimulus("Bunyi yang terdengar: /$letter/.", 'multiple_choice');
    $check($text === 'Dengarkan bunyinya, lalu pilih huruf yang sesuai.');
    $check(! str_contains($text, "/$letter/"));
}
$check(StudentQuestionText::stimulus('Ibu membaca buku.', 'audio_comprehension') === 'Dengarkan rekaman, lalu pilih jawaban yang sesuai.');
$check(StudentQuestionText::stimulus('Lihat gambar apel.', 'multiple_choice') === 'Lihat gambar apel.');
foreach (['multiple_choice', 'short_answer', 'essay', 'oral_reading', 'audio_comprehension', 'word_arrangement', 'matching', 'true_false'] as $type) {
    $check(StudentQuestionText::stimulus('Lihat gambar apel.', $type) === ($type === 'audio_comprehension'
        ? 'Dengarkan rekaman, lalu pilih jawaban yang sesuai.' : 'Lihat gambar apel.'));
}
$check(StudentQuestionText::hint('Dengarkan bunyi awalnya.', ['b']) === 'Dengarkan bunyi awalnya.');
$check(StudentQuestionText::hint('Huruf b adalah jawaban.', ['b']) === null);
$check(StudentQuestionText::hint('Jawabannya buku.', ['buku']) === null);
$check(StudentQuestionText::hint('Pilih Benar atau Salah.', ['Benar']) === 'Pilih Benar atau Salah.');
echo "Student question text: PASS\n";
