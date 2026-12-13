<?php

namespace App\Services;

final class StudentQuestionText
{
    public static function stimulus(?string $text, string $type): ?string
    {
        if ($type === 'audio_comprehension' && $text !== null && trim($text) !== '') {
            return 'Dengarkan rekaman, lalu pilih jawaban yang sesuai.';
        }

        if ($text !== null && preg_match('/^\s*Bunyi yang terdengar\s*:\s*\/[\pL]+\/\s*\.?\s*$/iu', $text)) {
            return 'Dengarkan bunyinya, lalu pilih huruf yang sesuai.';
        }

        return $text;
    }

    public static function hint(?string $hint, array $answers): ?string
    {
        if ($hint === null) return null;
        foreach ($answers as $answer) {
            $answer = trim((string) $answer);
            if ($answer === '') continue;
            if (in_array(mb_strtolower($answer), ['benar', 'salah'], true)
                && preg_match('/\bbenar\b/iu', $hint) && preg_match('/\bsalah\b/iu', $hint)) continue;
            if (mb_strlen($answer) === 1) {
                $letter = preg_quote($answer, '/');
                if (preg_match('/\/'.$letter.'\/|\bhuruf\s+'.$letter.'\b|\b(?:jawaban|pilih|adalah)\s+'.$letter.'\b/iu', $hint)) return null;
            } elseif (preg_match('/(?<![\pL\pN])'.preg_quote($answer, '/').'(?![\pL\pN])/iu', $hint)) {
                return null;
            }
        }
        return $hint;
    }
}
