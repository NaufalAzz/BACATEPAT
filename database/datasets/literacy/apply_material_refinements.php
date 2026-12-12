<?php
$root = dirname(__DIR__, 3);
require $root.'/api/vendor/autoload.php';
$app = require $root.'/api/bootstrap/app.php';
$app->make(Illuminate\Contracts\Console\Kernel::class)->bootstrap();
use Illuminate\Support\Facades\DB;

if (config('database.connections.mysql.database') !== 'bacatepat') throw new RuntimeException('Wrong database.');
$runtime = json_decode(file_get_contents($root.'/.runtime/services.json'), true);
if (($runtime['generation'] ?? null) !== 'HOLD') throw new RuntimeException('Gemini must remain in HOLD mode.');
$backup = realpath($argv[1] ?? '') ?: throw new RuntimeException('Provide a verified SQL backup path.');
$backupDir = realpath($root.'/database/private/backups');
if (!str_starts_with(strtolower($backup), strtolower($backupDir.DIRECTORY_SEPARATOR))) throw new RuntimeException('Backup must be in database/private/backups.');
$checksum = trim(explode(' ', file_get_contents($backup.'.sha256'))[0]);
if (!is_file($backup) || hash_file('sha256', $backup) !== $checksum) throw new RuntimeException('Verified backup missing.');
$data = json_decode(file_get_contents(__DIR__.'/material_refinements.json'), true, 512, JSON_THROW_ON_ERROR);
if (count($data['drafts']) !== 60 || count($data['active']) !== 12) throw new RuntimeException('Unexpected refinement count.');
$changed = ['draft'=>0,'active'=>0];
DB::transaction(function () use ($data, &$changed) {
    foreach ($data['drafts'] as $draft) {
        $row = DB::table('materials')->where('teacher_id', 900001)->where('title', $draft['title'])->lockForUpdate()->first();
        if (!$row || $row->status !== 'draft') throw new RuntimeException('Draft mismatch: '.$draft['title']);
        $classes = DB::table('material_classes')->where('material_id', $row->id)->orderBy('class_id')->pluck('class_id')->all();
        if ($classes !== [900101,900102]) throw new RuntimeException('Class scope mismatch: '.$row->id);
        $existing = json_decode($row->content_blocks ?? '[]', true);
        if (count($existing) !== count($draft['blocks'])) throw new RuntimeException('Block count mismatch: '.$row->id);
        foreach ($existing as $i=>$block) {
            unset($block['keterangan']);
            $expected = $draft['blocks'][$i]; unset($expected['keterangan']);
            if ($block != $expected) throw new RuntimeException('Content mismatch: '.$row->id);
        }
        $updated = json_encode($draft['blocks'], JSON_UNESCAPED_UNICODE|JSON_UNESCAPED_SLASHES);
        if (json_decode($row->content_blocks, true) != $draft['blocks']) {
            DB::table('materials')->where('id',$row->id)->update(['content_blocks'=>$updated]);
            $changed['draft']++;
        }
    }
    foreach ($data['active'] as $id=>$material) {
        $row = DB::table('materials')->where('id',$id)->lockForUpdate()->first();
        if (!$row || (int)$row->teacher_id !== 900001 || $row->status !== 'active') throw new RuntimeException('Active mismatch: '.$id);
        $blocks = $material['blocks'];
        $text = implode("\n\n", array_column($blocks,'teks'));
        $updated = json_encode($blocks, JSON_UNESCAPED_UNICODE|JSON_UNESCAPED_SLASHES);
        if ($row->content !== $text || json_decode($row->content_blocks??'null',true) != $blocks) {
            DB::table('materials')->where('id',$id)->update([
                'content'=>$text,'content_blocks'=>$updated,
                'objectives'=>$id==900502?'Mengenali huruf awal dan akhir pada kata sederhana.':$material['objectives'],
                'estimated_minutes'=>$material['estimated_minutes']]);
            $changed['active']++;
        }
    }
});
echo json_encode(['changed'=>$changed,'total'=>DB::table('materials')->count(),
    'draft'=>DB::table('materials')->where('status','draft')->count(),
    'active'=>DB::table('materials')->where('status','active')->count()]), PHP_EOL;
