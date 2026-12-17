<?php

namespace App\Http\Controllers;

use App\Jobs\GenerateDrafts;
use App\Services\StudioDraft;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\Rule;

class AiDraftController
{
    public function availability()
    {
        if (str_starts_with(request()->user()?->username ?? '', 'public-demo-')) return ['data' => ['available' => false, 'web_research' => false, 'demo' => true]];
        return ['data' => ['available' => StudioDraft::providerReady(), 'web_research' => false]];
    }

    public function index(Request $request)
    {
        return DB::table('ai_draft_requests')->where('teacher_id', $request->user()->id)
            ->orderByDesc('id')->paginate(15, ['id', 'kind', 'status', 'parameters', 'result_ids', 'created_at']);
    }

    public function create(Request $request, string $kind)
    {
        abort_unless(in_array($kind, ['materi', 'soal'], true), 404);
        $rules = [
            'aspek' => 'required|in:huruf,suku_kata,kata,kalimat', 'tingkat' => 'required|integer|between:1,3',
            'tema' => 'required|string|min:3|max:120', 'tujuan' => 'nullable|string|max:500',
            'catatan' => 'nullable|string|max:1000', 'kesulitan' => 'nullable|in:dasar,menengah,lanjutan',
            'format' => 'nullable|in:lengkap,ringkas,contoh,cerita',
            'referensi_materi_id' => ['nullable', 'integer', Rule::exists('materials', 'id')->where('teacher_id', $request->user()->id)->where('status', 'active')->where('aspect_code', $request->input('aspek'))->where('level', $request->input('tingkat'))],
        ];
        if ($kind === 'soal') $rules += ['tipe' => 'required|in:'.implode(',', array_keys(StudioDraft::TYPES)), 'jumlah' => 'required|integer|between:1,10'];
        $data = $request->validate($rules);
        foreach (['tema', 'tujuan', 'catatan'] as $field) if (isset($data[$field])) {
            $data[$field] = trim($data[$field]);
            if ($field === 'tema' && $data[$field] === '') abort(422, 'Isi topik pembelajaran.');
        }
        StudioDraft::scope($data);
        abort_unless(StudioDraft::providerReady(), 503, 'Penyedia DeepSeek belum dikonfigurasi atau sedang HOLD.');
        return DB::transaction(function () use ($request, $kind, $data) {
            $teacher = $request->user()->id;
            DB::table('users')->orderBy('id')->lockForUpdate()->first(['id']);
            DB::table('users')->where('id', $teacher)->lockForUpdate()->firstOrFail();
            $today = DB::table('ai_draft_requests')->whereDate('created_at', today());
            abort_if((clone $today)->where('teacher_id', $teacher)->count() >= max(1, (int) config('services.studio.teacher_daily_limit')) || (clone $today)->count() >= max(1, (int) config('services.studio.global_daily_limit')), 429, 'Batas harian Studio Kreasi tercapai.');
            abort_if(DB::table('ai_draft_requests')->where('teacher_id', $teacher)->where('status', 'queued')->exists(), 409, 'Permintaan sebelumnya masih diproses.');
            $id = DB::table('ai_draft_requests')->insertGetId(['teacher_id' => $teacher, 'kind' => $kind, 'parameters' => json_encode($data, JSON_UNESCAPED_UNICODE | JSON_THROW_ON_ERROR), 'created_at' => now(), 'updated_at' => now()]);
            GenerateDrafts::dispatch($id)->onConnection('database')->onQueue('studio')->afterCommit();
            return response()->json(['data' => ['id' => $id, 'status' => 'queued']], 202);
        });
    }

    public function show(Request $request, int $id)
    {
        $row = DB::table('ai_draft_requests')->where('teacher_id', $request->user()->id)->where('id', $id)->firstOrFail();
        $payload = json_decode($row->result_payload ?? '{}', true);
        return ['data' => ['id' => $id, 'kind' => $row->kind, 'status' => $row->status, 'parameters' => json_decode($row->parameters, true), 'items' => $payload['items'] ?? [], 'error' => $payload['error'] ?? null, 'usage' => $payload['usage'] ?? null, 'result_ids' => json_decode($row->result_ids ?? '[]', true)]];
    }

    public function save(Request $request, int $id)
    {
        $data = $request->validate(['items' => 'required|array|min:1|max:10', 'items.*' => 'required|array']);
        return DB::transaction(function () use ($request, $id, $data) {
            $query = DB::table('ai_draft_requests')->where('teacher_id', $request->user()->id)->where('id', $id);
            $row = $query->lockForUpdate()->firstOrFail();
            $existing = json_decode($row->result_ids ?? '[]', true);
            if ($existing) return ['data' => ['ids' => $existing, 'already_saved' => true]];
            abort_unless($row->status === 'succeeded', 409, 'Hasil belum siap untuk disimpan.');
            $params = json_decode($row->parameters, true);
            $originalPayload = json_decode($row->result_payload, true);
            $generated = $originalPayload['items'] ?? [];
            abort_unless(count($data['items']) <= count($generated) && count($data['items']) > 0, 422, 'Pilih hasil yang tersedia.');
            $items = StudioDraft::validateResult($row->kind, $row->kind === 'materi' ? $params : array_merge($params, ['jumlah' => count($data['items'])]), ['items' => array_values($data['items'])], true);
            $ids = [];
            foreach ($items as $item) {
                if ($row->kind === 'materi') {
                    $content = implode("\n\n", array_column($item['blok'], 'teks'));
                    $ids[] = DB::table('materials')->insertGetId(['teacher_id' => $row->teacher_id, 'aspect_code' => $params['aspek'], 'level' => $params['tingkat'], 'title' => $item['judul'], 'description' => $item['deskripsi'], 'objectives' => $item['tujuan'], 'content' => $content, 'content_blocks' => json_encode($item['blok'], JSON_UNESCAPED_UNICODE), 'status' => 'draft', 'ai_generated' => 1]);
                    continue;
                }
                abort_if(DB::table('questions')->where('teacher_id', $row->teacher_id)->where('prompt', $item['pertanyaan'])->exists(), 409, 'Soal yang sama sudah ada di bank soal.');
                $type = StudioDraft::TYPES[$params['tipe']];
                $assessment = $item['penilaian'] ?? [];
                if ($type === 'audio_comprehension') abort_unless(DB::table('learning_attachments')->where('id', $assessment['audio_id'])->where('teacher_id', $row->teacher_id)->where('mime', 'like', 'audio/%')->exists(), 422, 'Audio soal belum tersedia atau tidak dapat diakses.');
                $assessment['skor_maksimal'] = 100;
                $materialId = $params['referensi_materi_id'] ?? null;
                if ($materialId) abort_unless(DB::table('materials')->where('id', $materialId)->where('teacher_id', $row->teacher_id)->where('status', 'active')->exists(), 422, 'Materi referensi tidak tersedia.');
                $id = DB::table('questions')->insertGetId(['teacher_id' => $row->teacher_id, 'material_id' => $materialId, 'aspect_code' => $params['aspek'], 'level' => $params['tingkat'], 'question_type' => $type, 'usage_scope' => 'practice', 'prompt' => $item['pertanyaan'], 'stimulus_text' => $item['stimulus'] ?? null, 'target_text' => $item['teks_target'] ?? null, 'assessment' => json_encode($assessment, JSON_UNESCAPED_UNICODE), 'review_status' => 'draft', 'ai_generated' => 1]);
                $options = $type === 'true_false' ? ['Benar', 'Salah'] : ($item['opsi_jawaban'] ?? []);
                foreach ($options as $position => $option) DB::table('question_options')->insert(['question_id' => $id, 'position' => $position + 1, 'option_text' => $option, 'is_correct' => $option === ($item['kunci_jawaban'] ?? null)]);
                $ids[] = $id;
            }
            $query->update(['result_ids' => json_encode($ids), 'result_payload' => json_encode(['items' => $items] + (isset($originalPayload['usage']) ? ['usage' => $originalPayload['usage']] : []), JSON_UNESCAPED_UNICODE), 'updated_at' => now()]);
            return ['data' => ['ids' => $ids, 'already_saved' => false]];
        });
    }
}
