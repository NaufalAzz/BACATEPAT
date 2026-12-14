<?php

namespace App\Jobs;

use App\Services\StudioDraft;
use Illuminate\Contracts\Queue\ShouldQueue;
use Illuminate\Foundation\Queue\Queueable;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Http;
use Throwable;

class GenerateDrafts implements ShouldQueue
{
    use Queueable;

    public int $tries = 1;
    public int $timeout = 75;

    public function __construct(public readonly int $draftId) {}

    public function handle(): void
    {
        $job = DB::table('ai_draft_requests')->find($this->draftId);
        if (!$job || $job->status !== 'queued') return;
        if (!StudioDraft::providerReady()) {
            $this->markFailed($job, 'Penyedia belum aktif.'); return;
        }
        $parameters = json_decode($job->parameters, true, flags: JSON_THROW_ON_ERROR);
        $reference = !empty($parameters['referensi_materi_id'])
            ? DB::table('materials')->where('id', $parameters['referensi_materi_id'])->where('teacher_id', $job->teacher_id)->where('status', 'active')->first(['title', 'objectives', 'content']) : null;
        if (!empty($parameters['referensi_materi_id']) && !$reference) { $this->markFailed($job, 'Referensi tidak tersedia.'); return; }
        $started = microtime(true);
        $usage = ['input_tokens' => null, 'output_tokens' => null];
        try {
            $response = Http::timeout(min(65, max(5, (int) config('services.studio.timeout'))))
                ->withToken(config('services.studio.key'))->acceptJson()->withoutRedirecting()
                ->post(StudioDraft::providerEndpoint('chat/completions'), [
                    'model' => config('services.studio.model'),
                    'response_format' => ['type' => 'json_object'],
                    'max_tokens' => min(12000, max(500, (int) config('services.studio.max_output_tokens'))),
                    'messages' => StudioDraft::prompt($job->kind, $parameters, $reference),
                ]);
            $body = $response->json();
            $usage = StudioDraft::tokenUsage($body);
            $totalTokens = is_int($body['usage']['total_tokens'] ?? null) && $body['usage']['total_tokens'] >= 0
                ? $body['usage']['total_tokens'] : null;
            if (!$response->successful()) throw new \RuntimeException(match (StudioDraft::providerError($response->status(), $body['error']['code'] ?? null)) {
                'authentication_failed' => 'Kredensial penyedia ditolak.',
                'insufficient_scope' => 'Kunci penyedia tidak memiliki izin yang diperlukan.',
                'model_not_in_plan' => 'Model tidak tersedia pada paket penyedia.',
                'allowance_exhausted', 'quota_exhausted' => 'Kuota atau saldo penyedia habis.',
                'not_found' => 'Model atau alamat penyedia tidak ditemukan.',
                'rate_limited' => 'Batas permintaan penyedia tercapai.',
                'timeout' => 'Penyedia terlalu lama merespons.',
                default => 'Penyedia belum dapat memproses permintaan.'
            });
            if (($body['choices'][0]['finish_reason'] ?? null) !== 'stop') throw new \UnexpectedValueException('Hasil penyedia terpotong atau belum lengkap.');
            $content = $body['choices'][0]['message']['content'] ?? null;
            if (!is_string($content) || trim($content) === '') throw new \UnexpectedValueException('Penyedia mengembalikan hasil kosong.');
            $items = StudioDraft::validateResult($job->kind, $parameters, json_decode($content, true, flags: JSON_THROW_ON_ERROR));
            DB::transaction(function () use ($job, $items, $usage, $totalTokens, $started) {
                $query = DB::table('ai_draft_requests')->where('id', $job->id);
                if ($query->lockForUpdate()->first()->status !== 'queued') return;
                $query->update(['status' => 'succeeded', 'result_payload' => json_encode(['items' => $items, 'usage' => ['input_tokens' => $usage['input_tokens'], 'output_tokens' => $usage['output_tokens'], 'total_tokens' => $totalTokens]], JSON_UNESCAPED_UNICODE | JSON_THROW_ON_ERROR), 'updated_at' => now()]);
                DB::table('ai_usage_logs')->insert(['teacher_id' => $job->teacher_id, 'job_type' => $job->kind === 'materi' ? 'material_generation' : 'question_generation', 'model_name' => config('services.studio.model'), ...$usage, 'status' => 'succeeded', 'duration_ms' => (int) ((microtime(true) - $started) * 1000)]);
            });
        } catch (Throwable $error) {
            $safeMessages = ['Kredensial penyedia ditolak.', 'Kunci penyedia tidak memiliki izin yang diperlukan.', 'Model tidak tersedia pada paket penyedia.', 'Kuota atau saldo penyedia habis.', 'Model atau alamat penyedia tidak ditemukan.', 'Batas permintaan penyedia tercapai.', 'Penyedia terlalu lama merespons.', 'Penyedia belum dapat memproses permintaan.', 'Hasil penyedia terpotong atau belum lengkap.', 'Penyedia mengembalikan hasil kosong.'];
            $message = $error instanceof \Illuminate\Validation\ValidationException ? 'Hasil tidak memenuhi aturan materi atau soal.'
                : (in_array($error->getMessage(), $safeMessages, true) ? $error->getMessage() : 'Generasi gagal. Periksa koneksi atau coba lagi.');
            $this->markFailed($job, $message, (int) ((microtime(true) - $started) * 1000), $usage);
        }
    }

    private function markFailed(object $job, string $message, ?int $duration = null, array $usage = []): void
    {
        DB::transaction(function () use ($job, $message, $duration, $usage) {
            $query = DB::table('ai_draft_requests')->where('id', $job->id);
            if ($query->lockForUpdate()->first()?->status !== 'queued') return;
            $query->update(['status' => 'failed', 'result_payload' => json_encode(['error' => $message]), 'updated_at' => now()]);
            DB::table('ai_usage_logs')->insert(['teacher_id' => $job->teacher_id, 'job_type' => $job->kind === 'materi' ? 'material_generation' : 'question_generation', 'model_name' => config('services.studio.model'), 'input_tokens' => $usage['input_tokens'] ?? null, 'output_tokens' => $usage['output_tokens'] ?? null, 'status' => 'failed', 'duration_ms' => $duration]);
        });
    }

    public function failed(?Throwable $error): void
    {
        $job = DB::table('ai_draft_requests')->find($this->draftId);
        if ($job && $job->status === 'queued') $this->markFailed($job, 'Permintaan tidak dapat diselesaikan.');
    }
}
