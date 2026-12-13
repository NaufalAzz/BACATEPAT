<?php

namespace App\Services;

use Illuminate\Support\Collection;
use Illuminate\Support\Facades\DB;

class AdaptiveMistakeReview
{
    private const SKILLS = [
        'huruf' => [
            ['vokal', 'Huruf vokal', ['vokal'], ['vokal']],
            ['kapital_kecil', 'Huruf besar dan kecil', ['huruf kecil', 'huruf kapital'], ['huruf kecil', 'huruf kapital']],
            ['huruf_awal', 'Huruf awal kata', ['huruf awal', 'huruf pertama', 'mengawali', 'bunyi awal'], ['huruf awal', 'huruf pertama', 'bunyi awal']],
            ['huruf_akhir', 'Huruf akhir kata', ['huruf akhir', 'huruf terakhir', 'mengakhiri'], ['huruf akhir', 'huruf terakhir']],
            ['beda_b_d', 'Membedakan b dan d', ['b dan d', 'b atau d'], ['b dan d', 'b atau d']],
            ['beda_p_q', 'Membedakan p dan q', ['p dan q', 'p atau q'], ['p dan q', 'p atau q']],
        ],
        'suku_kata' => [
            ['memisahkan', 'Memisahkan suku kata', ['pisahkan', 'penggal'], ['memisahkan', 'penggal']],
            ['menggabungkan', 'Menggabungkan suku kata', ['gabungkan', 'susun suku kata'], ['menggabungkan', 'menyusun suku kata']],
        ],
        'kata' => [
            ['makna_kata', 'Makna kata', ['arti', 'makna', 'ciri'], ['arti', 'makna', 'ciri']],
        ],
        'kalimat' => [
            ['susun_kalimat', 'Menyusun kalimat', ['susun kata', 'susun kalimat'], ['kalimat', 'menyusun']],
        ],
    ];

    private static function hasAny(string $text, array $phrases): bool
    {
        foreach ($phrases as $phrase) if (str_contains($text, $phrase)) return true;
        return false;
    }

    public static function skill(string $aspect, string $type, string $prompt, ?string $objectives): ?array
    {
        if (! in_array($type, QuestionAssessment::TYPES, true) || ! $objectives) return null;
        $prompt = mb_strtolower($prompt);
        $objectives = mb_strtolower($objectives);
        foreach (self::SKILLS[$aspect] ?? [] as [$code, $label, $questionPhrases, $objectivePhrases]) {
            if (self::hasAny($prompt, $questionPhrases) && self::hasAny($objectives, $objectivePhrases)) {
                return ['code' => $code, 'label' => $label];
            }
        }
        return null;
    }

    public function forStudent(object $student, Collection $accessible, Collection $completed, bool $pending): array
    {
        $rows = DB::table('practice_attempt_answers as a')
            ->join('practice_attempts as p', 'p.id', '=', 'a.practice_attempt_id')
            ->leftJoin('questions as q', 'q.id', '=', 'a.question_id')
            ->where('p.student_id', $student->id)->where('p.status', 'completed')
            ->whereNotNull('a.answered_at')->whereNotNull('a.score')
            ->where('a.score', '>=', 0)->where('a.score', '<', 100)
            ->where(fn ($query) => $query->whereNull('p.assignment_id')->orWhereNotNull('p.assessment_published_at'))
            ->orderByDesc('a.answered_at')->orderByDesc('a.id')->limit(24)
            ->get(['a.aspect_code', 'a.level_snapshot', 'a.question_type', 'a.prompt_snapshot',
                'p.material_id', 'q.prompt as current_prompt', 'q.material_id as current_material_id']);

        $groups = [];
        foreach ($rows as $row) {
            $material = $accessible->firstWhere('id', $row->material_id);
            $skill = $material && $row->current_material_id == $row->material_id
                && $row->current_prompt === $row->prompt_snapshot
                    ? self::skill($row->aspect_code, $row->question_type, $row->prompt_snapshot, $material->objectives)
                    : null;
            $code = $skill['code'] ?? 'aspect';
            $key = $row->aspect_code.':'.$code;
            if (! isset($groups[$key])) $groups[$key] = [
                'aspect' => $row->aspect_code, 'skill' => $code === 'aspect' ? null : $code,
                'label' => $skill['label'] ?? null, 'count' => 0, 'level' => (int) $row->level_snapshot,
            ];
            $groups[$key]['count']++;
        }
        uasort($groups, fn ($a, $b) => $b['count'] <=> $a['count']);
        $items = array_slice(array_values($groups), 0, 3);
        foreach ($items as &$item) {
            $material = $accessible->where('aspect_code', $item['aspect'])
                ->sortBy(fn ($m) => abs((int) $m->level - $item['level']) * 100
                    + ($completed->has($m->id) ? 10 : 0) + $m->id / 1000000)->first();
            $item['material_id'] = $material?->id;
            $item['material_title'] = $material?->title;
            unset($item['level']);
        }
        unset($item);
        return ['items' => $items, 'pending' => $pending, 'recent_limit' => 24];
    }
}
