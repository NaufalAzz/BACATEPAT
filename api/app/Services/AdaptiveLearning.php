<?php

namespace App\Services;

use Illuminate\Support\Facades\DB;

class AdaptiveLearning
{
    private const ASPECTS = ['huruf', 'suku_kata', 'kata', 'kalimat'];

    public static function band(?float $score, bool $enough, bool $pending = false): string
    {
        if ($score === null) return $pending ? 'menunggu_penilaian' : 'belum_dinilai';
        if (! $enough) return 'data_belum_cukup';
        $limits = config('adaptive.thresholds');
        return match (true) {
            $score <= $limits['support'] => 'perlu_pendampingan',
            $score <= $limits['practice'] => 'perlu_latihan',
            $score <= $limits['developing'] => 'sedang_berkembang',
            $score <= $limits['good'] => 'sudah_baik',
            default => 'sangat_baik',
        };
    }

    public static function focus(array $aspects): string
    {
        $weak = [];
        foreach (self::ASPECTS as $aspect) {
            $item = $aspects[$aspect] ?? null;
            if ($item && $item['sufficient'] && $item['guidance_score'] < 80) {
                $weak[$aspect] = $item['guidance_score'];
            }
        }
        if ($weak) {
            asort($weak, SORT_NUMERIC);
            return array_key_first($weak);
        }
        foreach (self::ASPECTS as $aspect) {
            if (! ($aspects[$aspect]['sufficient'] ?? false)) return $aspect;
        }
        return 'kalimat';
    }

    public function forStudent(object $student): array
    {
        $pendingPractice = DB::table('practice_attempts')->where('student_id', $student->id)
            ->where('status', 'waiting_teacher')->pluck('aspect_code')->all();
        $pendingDiagnostic = DB::table('diagnostic_attempts')->where('student_id', $student->id)
            ->where('status', 'waiting_teacher')->exists();
        $recentHistory = DB::table('mastery_history as h')
            ->leftJoin('practice_attempts as p', 'p.id', '=', 'h.practice_attempt_id')
            ->where('h.student_id', $student->id)
            ->select(['h.id', 'h.aspect_code', 'h.score', 'h.observed_level', 'h.source_type',
                'h.practice_attempt_id', 'h.diagnostic_attempt_id', 'h.audio_evaluation_revision_id',
                'h.recorded_at', 'p.material_id'])
            ->selectRaw('ROW_NUMBER() OVER (PARTITION BY h.aspect_code ORDER BY h.recorded_at DESC, h.id DESC) AS history_rank');
        $historyByAspect = DB::query()->fromSub($recentHistory, 'recent_history')
            ->where('history_rank', '<=', 40)->orderBy('aspect_code')->orderBy('history_rank')->get()
            ->groupBy('aspect_code');
        $aspects = [];
        foreach (self::ASPECTS as $aspect) {
            $history = $historyByAspect->get($aspect, collect());
            $seen = []; $perMaterial = []; $rows = [];
            foreach ($history as $row) {
                if (! is_numeric($row->score) || $row->score < 0 || $row->score > 100) continue;
                $key = $row->practice_attempt_id ? 'practice:'.$row->practice_attempt_id
                    : ($row->diagnostic_attempt_id ? 'diagnostic:'.$row->diagnostic_attempt_id
                    : ($row->audio_evaluation_revision_id ? 'evaluation:'.$row->audio_evaluation_revision_id : 'history:'.$row->id));
                if (isset($seen[$key])) continue;
                $seen[$key] = true;
                $material = $row->material_id ? (string) $row->material_id : null;
                if ($material && ($perMaterial[$material] ?? 0) >= 2) continue;
                if ($material) $perMaterial[$material] = ($perMaterial[$material] ?? 0) + 1;
                $rows[] = $row;
                if (count($rows) === 8) break;
            }
            $distinct = [];
            foreach ($rows as $row) $distinct[$row->material_id ? 'material:'.$row->material_id
                : ($row->diagnostic_attempt_id ? 'diagnostic:'.$row->diagnostic_attempt_id
                : ($row->audio_evaluation_revision_id ? 'evaluation:'.$row->audio_evaluation_revision_id : 'other:'.$row->id))] = true;
            $enough = count($rows) >= 3 && count($distinct) >= 2;
            $weighted = 0; $weightTotal = 0;
            foreach ($rows as $i => $row) {
                $weight = 1 / (1 + $i * 0.16);
                $weighted += (float) $row->score * $weight;
                $weightTotal += $weight;
            }
            $score = $rows ? round($weighted / $weightTotal, 1) : null;
            $trend = 'insufficient';
            if (count($rows) >= 4 && $enough) {
                $recent = ((float) $rows[0]->score + (float) $rows[1]->score) / 2;
                $older = ((float) $rows[2]->score + (float) $rows[3]->score) / 2;
                $trend = $recent - $older >= 15 ? 'improving'
                    : ($older - $recent >= 15 ? 'declining' : 'stable');
            }
            $pending = in_array($aspect, $pendingPractice, true) || $pendingDiagnostic;
            $aspects[$aspect] = [
                'aspect' => $aspect, 'status' => self::band($score, $enough, $pending),
                'guidance_score' => $enough ? $score : null,
                'latest_score' => $rows ? (float) $rows[0]->score : null,
                'evidence_count' => count($rows), 'distinct_contexts' => count($distinct),
                'pending' => $pending, 'sufficient' => $enough,
                'trend' => $trend,
                'observed_level' => $rows ? (int) $rows[0]->observed_level : null,
                'sources' => array_values(array_unique(array_map(fn ($row) => $row->source_type, $rows))),
            ];
        }

        $accessible = app(MaterialLibrary::class)->accessible($student->id)
            ->get(['materials.id', 'materials.title', 'materials.aspect_code', 'materials.level', 'materials.objectives']);
        $completed = DB::table('material_completions')->where('student_id', $student->id)
            ->pluck('completed_at', 'material_id');
        $recentMaterials = DB::table('practice_attempts')->where('student_id', $student->id)
            ->whereNotNull('material_id')->orderByDesc('id')->limit(10)->pluck('material_id')->all();
        $teacherChoice = DB::table('recommendations')->where('student_id', $student->id)
            ->where('class_id', $student->current_class_id)->where('status', 'active')
            ->where('source', 'teacher')->orderByDesc('id')->first();
        $chosen = $teacherChoice ? $accessible->firstWhere('id', $teacherChoice->material_id) : null;
        $source = $chosen ? 'teacher' : 'system';
        $focus = self::focus($aspects);
        if ($chosen) $focus = $chosen->aspect_code;
        $state = $aspects[$focus];
        $targetLevel = $state['sufficient'] ? max(1, min(3, $state['observed_level'] ?: 1)) : 1;
        if ($state['sufficient'] && $state['guidance_score'] >= 80) $targetLevel = min(3, $targetLevel + 1);
        $fallback = false;
        if (! $chosen) {
            $candidates = $accessible->where('aspect_code', $focus)->values();
            $chosen = $candidates->sortBy(function ($m) use ($targetLevel, $completed, $recentMaterials) {
                return abs((int) $m->level - $targetLevel) * 100
                    + ($completed->has($m->id) ? 15 : 0)
                    + (in_array($m->id, $recentMaterials) ? 7 : 0) + $m->id / 1000000;
            })->first();
            if (! $chosen) {
                $chosen = $accessible->sortBy(fn ($m) => (int) $m->level * 10
                    + array_search($m->aspect_code, self::ASPECTS, true))->first();
                if ($chosen) {
                    $fallback = true;
                    $focus = $chosen->aspect_code;
                    $state = $aspects[$focus];
                }
            }
        }
        $reasonCode = $source === 'teacher' ? 'teacher_selected'
            : ($fallback ? 'available_foundation'
            : (! $state['sufficient'] ? 'insufficient_evidence'
            : ($state['trend'] === 'declining' ? 'recent_decline'
            : ($state['guidance_score'] >= 80 ? 'next_difficulty' : 'reinforce_recent_learning'))));
        $reason = match ($reasonCode) {
            'teacher_selected' => $teacherChoice->reason,
            'insufficient_evidence' => 'Mulai dari bacaan yang sesuai, lalu lihat hasil latihanmu.',
            'available_foundation' => 'Materi untuk langkah utama belum tersedia. Yuk, mulai dari bacaan yang ada.',
            'next_difficulty' => 'Hasil latihanmu sudah baik. Yuk, coba langkah berikutnya.',
            'recent_decline' => 'Hasil terakhirmu berbeda dari sebelumnya. Yuk, coba lagi dengan tenang.',
            default => 'Yuk, berlatih lagi pada bagian ini agar makin lancar.',
        };
        $mistakes = app(AdaptiveMistakeReview::class)->forStudent(
            $student, $accessible, $completed, $pendingDiagnostic || count($pendingPractice) > 0
        );
        $candidateIds = collect($mistakes['items'])->pluck('material_id')->push($chosen?->id)->filter()->unique()->all();
        $materialById = $accessible->keyBy('id');
        $teacherId = DB::table('classes')->where('id', $student->current_class_id)->value('teacher_id');
        $practiceIds = $candidateIds ? DB::table('questions')->whereIn('material_id', $candidateIds)
            ->where('teacher_id', $teacherId)->where('review_status', 'approved')
            ->whereIn('usage_scope', ['practice', 'both'])
            ->when(! $student->parent_consent, fn ($q) => $q->where('question_type', '!=', 'oral_reading'))
            ->get(['material_id', 'aspect_code', 'level'])
            ->filter(fn ($q) => ($m = $materialById->get($q->material_id))
                && $q->aspect_code === $m->aspect_code && (int) $q->level === (int) $m->level)
            ->pluck('material_id')->all() : [];
        foreach ($mistakes['items'] as &$item) {
            $item['practice_available'] = in_array($item['material_id'], $practiceIds);
        }
        unset($item);
        return [
            'aspects' => $aspects, 'focus' => $focus,
            'recommendation' => $chosen ? [
                'material_id' => $chosen->id, 'title' => $chosen->title, 'aspect' => $chosen->aspect_code,
                'level' => (int) $chosen->level, 'source' => $source, 'reason_code' => $reasonCode,
                'reason' => $reason, 'completed_before' => $completed->has($chosen->id),
                'practice_available' => in_array($chosen->id, $practiceIds),
            ] : null,
            'evidence_note' => $state['sufficient'] ? 'Panduan berdasarkan hasil yang sudah dinilai.'
                : 'Hasil yang tersedia belum cukup untuk menilai penguasaan secara yakin.',
            'pending_assessment' => $pendingDiagnostic || count($pendingPractice) > 0,
            'mistake_review' => $mistakes,
            'patterns' => [],
            'pattern_note' => 'Soal belum memiliki metadata keterampilan khusus yang konsisten; panduan memakai aspek membaca.',
        ];
    }
}
