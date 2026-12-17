<?php

namespace App\Console\Commands;

use App\Services\LearningNarration;
use Illuminate\Console\Command;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;
use Illuminate\Support\Facades\Storage;
use RuntimeException;
use Throwable;

class ActivateReviewedSupertonicAudio extends Command
{
    protected $signature = 'supertonic:activate-reviewed {--execute : Apply reviewed clips (default is dry-run)} {--package= : Read an isolated reviewed package under private .runtime/supertonic/review-packages}';

    protected $description = 'Activate only manually approved, rights-verified Supertonic audio using stable curriculum IDs and exact text hashes.';

    public function handle(): int
    {
        $privateRoot = dirname(base_path());
        $package = (string) $this->option('package');
        if ($package !== '' && !preg_match('/^[A-Za-z0-9][A-Za-z0-9._-]{0,79}$/D', $package)) {
            $this->error('Nama paket review tidak valid. Tidak ada perubahan.');
            return self::FAILURE;
        }
        $reviewDir = $privateRoot.'/.runtime/supertonic/'.($package === '' ? 'review-pending' : 'review-packages/'.$package);
        $manifestPath = $reviewDir.'/manifest.json';
        $decisionsPath = $reviewDir.'/review-decisions.json';
        $indexPath = base_path('resources/supertonic/curriculum-index.json');

        try {
            $manifest = $this->readJson($manifestPath);
            $decisions = $this->readJson($decisionsPath);
            $index = $this->readJson($indexPath);
        } catch (Throwable) {
            $this->error('Manifest, keputusan review, atau indeks kurikulum tidak tersedia/valid.');
            return self::FAILURE;
        }

        if (($manifest['provider'] ?? null) !== 'supertonic-3' || ($index['provider'] ?? null) !== 'supertonic-3'
            || ($index['schema_version'] ?? null) !== 1 || ($index['hash_algorithm'] ?? null) !== 'sha256-utf8-exact') {
            $this->error('Provider atau versi indeks tidak sesuai. Tidak ada perubahan.');
            return self::FAILURE;
        }

        $items = array_values(array_filter($manifest['items'] ?? [], static fn ($item) =>
            in_array($item['kind'] ?? null, ['material', 'animation'], true) && empty($item['ready_reference'])
        ));
        $entriesByHash = [];
        foreach ($index['entries'] ?? [] as $entry) {
            $signature = ($entry['kind'] ?? '').':'.($entry['text_sha256'] ?? '');
            $entriesByHash[$signature][] = $entry;
        }
        if (count($items) !== 46 || count($index['entries'] ?? []) !== count($items)) {
            $this->error('Jumlah manifest/index tidak sesuai dengan paket review 46 klip. Tidak ada perubahan.');
            return self::FAILURE;
        }
        foreach ($items as $item) {
            $signature = ($item['kind'] ?? '').':'.($item['sha256'] ?? '');
            $mapped = $entriesByHash[$signature] ?? [];
            if (count($mapped) !== 1 || ($mapped[0]['curriculum_id'] ?? '') === ''
                || !preg_match('/^[a-f0-9]{64}$/D', (string) ($mapped[0]['material_text_sha256'] ?? ''))
                || (($item['kind'] ?? null) === 'material' && !hash_equals((string) $item['sha256'], (string) $mapped[0]['material_text_sha256']))
                || (($item['kind'] ?? null) === 'animation' && (int) ($mapped[0]['step'] ?? 0) !== (int) ($item['step'] ?? 0))) {
                $this->error('Ada klip yang tidak memiliki pemetaan kurikulum/hash yang unik. Tidak ada perubahan.');
                return self::FAILURE;
            }
        }

        $counts = ['approved' => 0, 'rejected' => 0, 'pending' => 0];
        $prepared = [];
        $storage = Storage::disk('local');

        foreach ($items as $item) {
            $kind = (string) ($item['kind'] ?? '');
            $localReviewId = (string) ($item['id'] ?? '');
            $step = (int) ($item['step'] ?? 0);
            $reviewKey = $kind.':'.$localReviewId.':'.$step;
            $decision = $decisions[$reviewKey] ?? [];
            $status = ($decision['status'] ?? null) === 'approved' ? 'approved'
                : (($decision['status'] ?? null) === 'rejected' ? 'rejected' : 'pending');
            $counts[$status]++;
            if ($status !== 'approved') {
                continue;
            }

            $text = (string) ($item['text'] ?? '');
            $textHash = (string) ($item['sha256'] ?? '');
            $signature = $kind.':'.$textHash;
            $curriculumEntries = $entriesByHash[$signature] ?? [];
            $clip = $reviewDir.'/clips/'.$textHash.'.mp3';
            $rightsVerified = ($decision['distribution_rights_verified'] ?? false) === true
                && is_string($decision['distribution_rights_evidence'] ?? null)
                && strlen(trim($decision['distribution_rights_evidence'])) >= 12;

            if (!$rightsVerified || $text === '' || !preg_match('/^[a-f0-9]{64}$/D', $textHash)
                || !hash_equals($textHash, hash('sha256', $text))
                || !is_file($clip)
                || !hash_equals($textHash, (string) ($decision['sha256'] ?? ''))
                || !preg_match('/^[a-f0-9]{64}$/D', (string) ($decision['audio_sha256'] ?? ''))
                || !hash_equals((string) $decision['audio_sha256'], hash_file('sha256', $clip))
                || count($curriculumEntries) !== 1) {
                $this->error('Klip disetujui tidak memiliki bukti hak, checksum, atau pemetaan kurikulum yang valid. Tidak ada perubahan.');
                return self::FAILURE;
            }

            $mapping = $curriculumEntries[0];
            if (($mapping['curriculum_id'] ?? '') === ''
                || !preg_match('/^[a-f0-9]{64}$/D', (string) ($mapping['material_text_sha256'] ?? ''))
                || ($kind === 'animation' && (int) ($mapping['step'] ?? 0) !== $step)) {
                $this->error('Identitas kurikulum atau langkah animasi tidak valid. Tidak ada perubahan.');
                return self::FAILURE;
            }

            $material = $this->resolveMaterial((string) $mapping['material_text_sha256']);
            if (!$material) {
                $this->error('Materi '.$mapping['curriculum_id'].' tidak cocok tepat satu kali dengan hash produksi. Tidak ada perubahan.');
                return self::FAILURE;
            }

            if ($kind === 'material' && !hash_equals((string) $material->content, $text)) {
                $this->error('Teks narasi tidak cocok dengan isi materi produksi. Tidak ada perubahan.');
                return self::FAILURE;
            }

            $entry = [
                'kind' => $kind,
                'curriculum_id' => (string) $mapping['curriculum_id'],
                'material_id' => (int) $material->id,
                'material_text_sha256' => (string) $mapping['material_text_sha256'],
                'text' => $text,
                'clip' => $clip,
                'hash' => LearningNarration::supertonicHash($text),
                'step' => $step,
            ];

            if ($kind === 'animation') {
                $contentBlocks = DB::table('materials')->where('id', $material->id)->value('content_blocks');
                $target = $this->resolveAnimationStep($contentBlocks, $step, $text, $textHash);
                if (!$target) {
                    $this->error('Teks/langkah animasi tidak cocok tepat dengan materi '.$mapping['curriculum_id'].'. Tidak ada perubahan.');
                    return self::FAILURE;
                }
                $oldRef = $target['data']['audio_ref'] ?? null;
                if ($oldRef && (($oldRef['provider'] ?? null) !== 'supertonic-3' || ($oldRef['hash'] ?? null) !== $entry['hash'])) {
                    $this->error('Referensi audio berbeda sudah terpasang. Tidak ada perubahan.');
                    return self::FAILURE;
                }
                $entry['block_index'] = $target['block'];
                $entry['step_index'] = $target['step'];
            }

            $relative = 'learning-audio/'.$entry['hash'].'/audio.mp3';
            $absolute = $storage->path($relative);
            if (is_file($absolute) && !hash_equals(hash_file('sha256', $absolute), hash_file('sha256', $clip))) {
                $this->error('File audio yang sudah tersimpan memiliki checksum berbeda. Tidak ada perubahan.');
                return self::FAILURE;
            }
            if (Schema::hasTable('jobs') && DB::table('jobs')->where('queue', 'learning-audio')->where('payload', 'like', '%'.$entry['hash'].'%')->exists()) {
                $this->error('Klip memiliki job lama; antrean tidak disentuh dan aktivasi dibatalkan.');
                return self::FAILURE;
            }
            $prepared[] = $entry;
        }

        $materialCount = count(array_filter($prepared, static fn ($entry) => $entry['kind'] === 'material'));
        $animationCount = count($prepared) - $materialCount;
        $mode = $this->option('execute') ? 'Aktivasi' : 'Dry-run';
        $this->line($mode.': '.$counts['approved'].' disetujui, '.$counts['rejected'].' ditolak, '.$counts['pending'].' menunggu; '
            .$materialCount.' narasi dan '.$animationCount.' audio langkah siap dipetakan.');

        if (!$this->option('execute') || $prepared === []) {
            if ($prepared !== []) {
                $this->comment('Belum ada perubahan. Jalankan --execute hanya setelah meninjau dry-run dan hak distribusi.');
            }
            return self::SUCCESS;
        }

        if (config('learning_audio.enabled')) {
            $this->error('TTS harus tetap nonaktif pada hosting sebelum aktivasi. Tidak ada perubahan.');
            return self::FAILURE;
        }

        $createdFiles = [];
        try {
            DB::transaction(function () use ($prepared, $storage, &$createdFiles): void {
                foreach ($prepared as $entry) {
                    $material = DB::table('materials')->where('id', $entry['material_id'])->lockForUpdate()->first(['content', 'content_blocks']);
                    if (!$material || !hash_equals((string) $entry['material_text_sha256'], hash('sha256', (string) $material->content))) {
                        throw new RuntimeException('Hash materi berubah setelah dry-run.');
                    }
                    if ($entry['kind'] === 'material' && !hash_equals((string) $material->content, $entry['text'])) {
                        throw new RuntimeException('Teks materi berubah setelah dry-run.');
                    }

                    $relative = 'learning-audio/'.$entry['hash'].'/audio.mp3';
                    $absolute = $storage->path($relative);
                    $audioQuery = DB::table('learning_audio')->where('hash', $entry['hash']);
                    $audio = $audioQuery->lockForUpdate()->first();
                    if ($audio && ((string) $audio->text !== $entry['text'] || $audio->status === 'processing'
                        || (!empty($audio->lease_until) && now()->parse($audio->lease_until)->isFuture()))) {
                        throw new RuntimeException('Provider row aktif atau teksnya berbeda.');
                    }
                    if (Schema::hasTable('jobs') && DB::table('jobs')->where('queue', 'learning-audio')->where('payload', 'like', '%'.$entry['hash'].'%')->exists()) {
                        throw new RuntimeException('Job antrean muncul saat aktivasi; antrean dipertahankan.');
                    }
                    if (!is_file($absolute)) {
                        if (!$storage->put($relative, file_get_contents($entry['clip']))) {
                            throw new RuntimeException('Penyimpanan audio gagal.');
                        }
                        $createdFiles[] = $relative;
                    } elseif (!hash_equals(hash_file('sha256', $absolute), hash_file('sha256', $entry['clip']))) {
                        throw new RuntimeException('File audio berubah setelah dry-run.');
                    }

                    $values = ['text' => $entry['text'], 'status' => 'ready', 'error_code' => null,
                        'available_at' => null, 'queued_at' => null, 'updated_at' => now()];
                    if ($audio) {
                        $audioQuery->update($values);
                    } else {
                        DB::table('learning_audio')->insert($values + ['hash' => $entry['hash'], 'created_at' => now()]);
                    }

                    if ($entry['kind'] === 'animation') {
                        $this->attachAnimationReference($entry, $material->content_blocks);
                    }
                }
            });
        } catch (Throwable) {
            foreach ($createdFiles as $file) {
                $storage->delete($file);
            }
            $this->error('Transaksi dibatalkan; perubahan DB di-rollback dan file baru dibersihkan.');
            return self::FAILURE;
        }

        $this->info('Aktivasi selesai: '.$materialCount.' narasi dan '.$animationCount.' langkah. Job TTS/legacy tidak diproses atau dihapus.');
        return self::SUCCESS;
    }

    private function readJson(string $path): array
    {
        if (!is_file($path)) {
            throw new RuntimeException('Required JSON missing.');
        }
        $value = json_decode((string) file_get_contents($path), true, 512, JSON_THROW_ON_ERROR);
        if (!is_array($value)) {
            throw new RuntimeException('Invalid JSON shape.');
        }
        return $value;
    }

    private function resolveMaterial(string $expectedHash): ?object
    {
        $matches = [];
        $demoOwners = DB::table('users')->where('username', 'like', 'public-demo-%')->select('id');
        foreach (DB::table('materials')->whereNotIn('teacher_id', $demoOwners)->select(['id', 'content'])->cursor() as $row) {
            if (hash_equals($expectedHash, hash('sha256', (string) $row->content))) {
                $matches[] = $row;
                if (count($matches) > 1) {
                    return null;
                }
            }
        }
        return count($matches) === 1 ? $matches[0] : null;
    }

    private function resolveAnimationStep(?string $contentBlocks, int $step, string $text, string $textHash): ?array
    {
        try {
            $blocks = json_decode($contentBlocks ?? '[]', true, 512, JSON_THROW_ON_ERROR);
        } catch (Throwable) {
            return null;
        }
        $steps = [];
        foreach (is_array($blocks) ? $blocks : [] as $blockIndex => $block) {
            if (($block['jenis'] ?? null) !== 'animation' || !is_array($block['steps'] ?? null)) {
                continue;
            }
            foreach ($block['steps'] as $stepIndex => $stepData) {
                $steps[] = ['block' => $blockIndex, 'step' => $stepIndex, 'data' => $stepData];
            }
        }
        $target = $steps[$step - 1] ?? null;
        if (!$target || !hash_equals($text, (string) ($target['data']['caption'] ?? ''))
            || !hash_equals($textHash, hash('sha256', (string) ($target['data']['caption'] ?? '')))) {
            return null;
        }
        return $target;
    }

    private function attachAnimationReference(array $entry, ?string $contentBlocks): void
    {
        try {
            $blocks = json_decode($contentBlocks ?? '[]', true, 512, JSON_THROW_ON_ERROR);
        } catch (Throwable) {
            throw new RuntimeException('Blok animasi tidak valid.');
        }
        $step = &$blocks[$entry['block_index']]['steps'][$entry['step_index']];
        if (!hash_equals((string) ($step['caption'] ?? ''), $entry['text'])) {
            unset($step);
            throw new RuntimeException('Caption berubah saat aktivasi.');
        }
        $existing = $step['audio_ref'] ?? null;
        if ($existing && (($existing['provider'] ?? null) !== 'supertonic-3' || ($existing['hash'] ?? null) !== $entry['hash'])) {
            unset($step);
            throw new RuntimeException('Referensi animasi berubah saat aktivasi.');
        }
        $step['audio_ref'] = ['provider' => 'supertonic-3', 'hash' => $entry['hash']];
        unset($step);
        DB::table('materials')->where('id', $entry['material_id'])->update([
            'content_blocks' => json_encode($blocks, JSON_UNESCAPED_UNICODE | JSON_THROW_ON_ERROR),
            'updated_at' => now(),
        ]);
    }
}
