<?php

namespace App\Services;

use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;
use Illuminate\Validation\Rule;

class MaterialLibrary
{
    public static function revision(object $material, iterable $classes = []): string
    {
        return hash('sha256', json_encode([
            $material->title, $material->description ?? null, $material->objectives ?? null,
            $material->aspect_code, $material->level, $material->status,
            $material->estimated_minutes ?? null, $material->cover_attachment_id ?? null,
            $material->content_blocks ?? null, $material->updated_at ?? null,
            collect($classes)->map(fn ($id) => (int) $id)->sort()->values()->all(),
        ], JSON_UNESCAPED_UNICODE));
    }

    public function accessible(int $studentId)
    {
        $student = DB::table('students')->where('id', $studentId)->where('status', 'aktif')->firstOrFail();
        $teacher = DB::table('classes')->where('id', $student->current_class_id)->value('teacher_id');
        $query = DB::table('materials')->where('teacher_id', $teacher)->where('status', 'active');
        if (!Schema::hasTable('material_classes')) return $query;
        return $query
            ->where(function ($q) use ($student) {
                $q->whereNotExists(fn ($sub) => $sub->selectRaw('1')->from('material_classes')->whereColumn('material_id', 'materials.id'))
                    ->orWhereExists(fn ($sub) => $sub->selectRaw('1')->from('material_classes')->whereColumn('material_id', 'materials.id')->where('class_id', $student->current_class_id));
            });
    }

    public static function safeUrl(?string $url, bool $youtube = false): ?string
    {
        if (!$url) return null;
        $parts = parse_url($url);
        $host = strtolower($parts['host'] ?? '');
        abort_unless(filter_var($url, FILTER_VALIDATE_URL) && ($parts['scheme'] ?? '') === 'https'
            && !isset($parts['user'], $parts['pass']) && !isset($parts['user'])
            && !filter_var($host, FILTER_VALIDATE_IP) && str_contains($host, '.')
            && !preg_match('/(^|\.)(localhost|local|internal|test)$/', $host), 422, 'Gunakan URL HTTPS publik yang valid.');
        if ($youtube) {
            abort_unless(in_array($host, ['youtube.com', 'www.youtube.com', 'youtu.be', 'www.youtube-nocookie.com'], true), 422, 'Gunakan tautan YouTube yang valid.');
            parse_str($parts['query'] ?? '', $query);
            $id = $host === 'youtu.be' ? trim($parts['path'] ?? '', '/') : ($query['v'] ?? basename($parts['path'] ?? ''));
            abort_unless(preg_match('/^[a-zA-Z0-9_-]{11}$/', $id), 422, 'ID video YouTube tidak valid.');
            return 'https://www.youtube-nocookie.com/embed/'.$id;
        }
        return $url;
    }

    public function save(Request $request, ?int $id): int
    {
        $owner = $request->user()->id;
        $data = $request->validate([
            'judul'=>'required|string|max:150', 'aspek'=>'required|exists:learning_aspects,code',
            'tingkat_kesulitan'=>'required|integer|between:1,3', 'konten'=>'required_without:blok|nullable|string|max:100000',
            'status'=>'sometimes|in:aktif,draft,arsip', 'deskripsi'=>'nullable|string|max:2000', 'tujuan'=>'nullable|string|max:4000',
            'durasi_menit'=>'nullable|integer|between:1,600', 'sampul_id'=>'nullable|uuid',
            'revision'=>'sometimes|string|size:64',
            'kelas'=>'sometimes|array|max:100', 'kelas.*'=>['integer','distinct', Rule::exists('classes','id')->where('teacher_id',$owner)],
            'blok'=>'sometimes|array|min:1|max:50', 'blok.*.jenis'=>'required|in:text,animation,image,video,youtube,audio,pdf',
            'blok.*.teks'=>'nullable|string|max:30000', 'blok.*.url'=>'nullable|string|max:2000',
            'blok.*.lampiran_id'=>'nullable|uuid', 'blok.*.keterangan'=>'nullable|string|max:1000',
            'blok.*.id'=>'nullable|string|max:80',
            'blok.*.alt'=>'nullable|string|max:300', 'blok.*.deskripsi'=>'nullable|string|max:1000',
            'blok.*.sumber'=>'nullable|string|max:1000', 'blok.*.atribusi'=>'nullable|string|max:1000',
            'blok.*.animation_type'=>'required_if:blok.*.jenis,animation|in:huruf,suku_kata,kata,kalimat',
            'blok.*.steps'=>'required_if:blok.*.jenis,animation|array|min:1|max:12',
            'blok.*.steps.*.caption'=>'required|string|max:300',
            'blok.*.steps.*.parts'=>'required|array|min:1|max:12',
            'blok.*.steps.*.parts.*'=>'required|string|max:80',
            'blok.*.steps.*.focus'=>'required|integer|min:0|max:11',
            'blok.*.steps.*.illustration'=>'nullable|in:apel,buku,ikan,bola,pensil,sapu,mata,pintu',
            'blok.*.steps.*.audio_path'=>'nullable|string|regex:/^assets\/audio\/alphabet\/(letters|words)\/[a-z]\.mp3$/',
            'blok.*.steps.*.audio_ref'=>'sometimes|array:provider,hash',
            'blok.*.steps.*.audio_ref.provider'=>'required_with:blok.*.steps.*.audio_ref|in:supertonic-3',
            'blok.*.steps.*.audio_ref.hash'=>'required_with:blok.*.steps.*.audio_ref|string|size:64|regex:/^[a-f0-9]{64}$/D',
        ]);
        $blocks = $data['blok'] ?? null;
        foreach ($blocks ?? [] as $position => $block) {
            if ($block['jenis'] === 'text') {
                abort_unless(trim($block['teks'] ?? '') !== '', 422, 'Blok teks belum diisi.');
            } elseif ($block['jenis'] === 'animation') {
                foreach ($block['steps'] as $step) abort_unless($step['focus'] < count($step['parts']), 422, 'Sorotan animasi harus menunjuk bagian yang tersedia.');
            } elseif ($block['jenis'] === 'youtube' || $block['jenis'] === 'video') {
                abort_unless(!empty($block['url']), 422, 'Tautan video belum diisi.');
                $block['url'] = self::safeUrl($block['url'], $block['jenis'] === 'youtube');
            } else {
                $asset = DB::table('learning_attachments')->where('id', $block['lampiran_id'] ?? '')->where('teacher_id', $owner)->first();
                $expected = ['image'=>'image/', 'audio'=>'audio/', 'pdf'=>'application/pdf'][$block['jenis']];
                abort_unless($asset && str_starts_with($asset->mime, $expected), 422, 'Lampiran tidak sesuai jenis blok atau tidak dapat diakses.');
            }
            $blocks[$position] = $block;
        }
        if (!empty($data['sampul_id'])) abort_unless(DB::table('learning_attachments')->where('id',$data['sampul_id'])->where('teacher_id',$owner)->where('mime','like','image/%')->exists(),422,'Sampul tidak tersedia.');
        return DB::transaction(function () use ($id, $owner, $data, $blocks) {
            $values = ['title'=>$data['judul'],'aspect_code'=>$data['aspek'],'level'=>$data['tingkat_kesulitan'],
                'content'=>$data['konten'] ?? implode("\n\n", array_column(array_filter($blocks ?? [], fn($b)=>$b['jenis']==='text'), 'teks'))];
            foreach (['deskripsi'=>'description','tujuan'=>'objectives','durasi_menit'=>'estimated_minutes','sampul_id'=>'cover_attachment_id'] as $input=>$column) {
                if (array_key_exists($input,$data)) $values[$column]=$data[$input];
            }
            if ($blocks !== null) $values['content_blocks']=json_encode($blocks, JSON_UNESCAPED_UNICODE);
            if (isset($data['status'])) $values['status']=['aktif'=>'active','draft'=>'draft','arsip'=>'archived'][$data['status']];
            if ($id) {
                $query=DB::table('materials')->where('id',$id)->where('teacher_id',$owner);
                $current=$query->lockForUpdate()->firstOrFail();
                if ($blocks !== null) {
                    $knownRefs = [];
                    try { $oldBlocks = json_decode($current->content_blocks ?? '[]', true, 512, JSON_THROW_ON_ERROR); }
                    catch (\JsonException) { $oldBlocks = []; }
                    foreach (is_array($oldBlocks) ? $oldBlocks : [] as $oldBlock) {
                        if (($oldBlock['jenis'] ?? null) !== 'animation') continue;
                        foreach ($oldBlock['steps'] ?? [] as $oldStep) {
                            $ref = $oldStep['audio_ref'] ?? null;
                            if (($ref['provider'] ?? null) === 'supertonic-3' && is_string($ref['hash'] ?? null)) {
                                $knownRefs[$ref['hash']] = (string) ($oldStep['caption'] ?? '');
                            }
                        }
                    }
                    foreach ($blocks as $block) {
                        if (($block['jenis'] ?? null) !== 'animation') continue;
                        foreach ($block['steps'] ?? [] as $step) {
                            $ref = $step['audio_ref'] ?? null;
                            if (!$ref) continue;
                            $caption = (string) ($step['caption'] ?? '');
                            abort_unless(isset($knownRefs[$ref['hash'] ?? '']) &&
                                hash_equals($knownRefs[$ref['hash']], $caption) &&
                                hash_equals(\App\Services\LearningNarration::supertonicHash($caption), $ref['hash']),
                                422, 'Referensi audio langkah tidak cocok dengan caption yang disetujui.');
                        }
                    }
                }
                if (isset($data['revision'])) {
                    $classes=DB::table('material_classes')->where('material_id',$id)->pluck('class_id');
                    abort_unless(hash_equals(self::revision($current,$classes), $data['revision']), 409, 'Materi telah diubah di tempat lain. Muat ulang sebelum menyimpan.');
                }
                $query->update($values);
            } else {
                foreach ($blocks ?? [] as $block) {
                    foreach ($block['steps'] ?? [] as $step) abort_unless(empty($step['audio_ref']), 422, 'Referensi audio hanya dapat dipasang melalui proses review Supertonic.');
                }
                $id=DB::table('materials')->insertGetId($values+['teacher_id'=>$owner]);
            }
            if (isset($data['kelas'])) {
                DB::table('material_classes')->where('material_id',$id)->delete();
                foreach ($data['kelas'] as $class) DB::table('material_classes')->insert(['material_id'=>$id,'class_id'=>$class]);
            }
            app(LearningNarration::class)->sync('material',$id);
            return $id;
        });
    }
}
