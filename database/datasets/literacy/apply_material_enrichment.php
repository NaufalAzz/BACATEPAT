<?php
$root = dirname(__DIR__, 3);
require $root.'/api/vendor/autoload.php';
$app = require $root.'/api/bootstrap/app.php';
$app->make(Illuminate\Contracts\Console\Kernel::class)->bootstrap();

use Illuminate\Support\Facades\DB;

if (config('database.connections.mysql.database') !== 'bacatepat') throw new RuntimeException('Unexpected database.');
$runtime = json_decode(file_get_contents($root.'/.runtime/services.json'), true);
if (($runtime['generation'] ?? null) !== 'HOLD') throw new RuntimeException('Gemini must remain in HOLD mode.');
$backup = realpath($argv[1] ?? '') ?: throw new RuntimeException('Provide verified SQL backup.');
$directory = realpath($root.'/database/private/backups');
if (!str_starts_with(strtolower($backup), strtolower($directory.DIRECTORY_SEPARATOR))) throw new RuntimeException('Backup path is outside private backups.');
$checksum = trim(explode(' ', file_get_contents($backup.'.sha256'))[0]);
if (hash_file('sha256', $backup) !== $checksum) throw new RuntimeException('Backup checksum mismatch.');
$data = json_decode(file_get_contents(__DIR__.'/material_refinements.json'), true, 512, JSON_THROW_ON_ERROR);
if (count($data['drafts']) !== 60 || count($data['active']) !== 12) throw new RuntimeException('Unexpected dataset size.');

$dryRun = in_array('--dry-run', $argv, true);
$changed = ['draft'=>0, 'active'=>0, 'video'=>0];
$stripAdded = static function (array $blocks): array {
    return array_values(array_filter($blocks, static fn ($block) => ($block['jenis'] ?? '') !== 'animation' && !in_array($block['keterangan'] ?? '', ['Rangkuman', 'Video pembelajaran terkait'], true)));
};
DB::transaction(function () use ($data, $stripAdded, &$changed, $dryRun) {
    foreach ($data['drafts'] as $draft) {
        $row = DB::table('materials')->where('teacher_id', 900001)->where('title', $draft['title'])->lockForUpdate()->first();
        if (!$row || $row->status !== 'draft') throw new RuntimeException('Draft mismatch: '.$draft['title']);
        $classes = DB::table('material_classes')->where('material_id', $row->id)->orderBy('class_id')->pluck('class_id')->all();
        if ($classes !== [900101, 900102]) throw new RuntimeException('Class scope mismatch: '.$row->id);
        $existing = json_decode($row->content_blocks ?? '[]', true, 512, JSON_THROW_ON_ERROR);
        $desired = $draft['blocks'];
        if ($stripAdded($existing) != $stripAdded($desired) && $existing != $desired) throw new RuntimeException('Content changed since dataset preparation: '.$row->id);
        if ($existing != $desired) {
            if (!$dryRun) DB::table('materials')->where('id', $row->id)->update(['content_blocks'=>json_encode($desired, JSON_UNESCAPED_UNICODE|JSON_UNESCAPED_SLASHES)]);
            $changed['draft']++;
        }
    }
    foreach ($data['active'] as $id=>$material) {
        $row = DB::table('materials')->where('id', $id)->lockForUpdate()->first();
        if (!$row || (int)$row->teacher_id !== 900001 || $row->status !== 'active') throw new RuntimeException('Active mismatch: '.$id);
        $existing = json_decode($row->content_blocks ?? '[]', true, 512, JSON_THROW_ON_ERROR);
        $desired = $material['blocks'];
        if ($stripAdded($existing) != $stripAdded($desired) && $existing != $desired) throw new RuntimeException('Content changed since dataset preparation: '.$id);
        if ($existing != $desired) {
            if (!$dryRun) DB::table('materials')->where('id', $id)->update(['content_blocks'=>json_encode($desired, JSON_UNESCAPED_UNICODE|JSON_UNESCAPED_SLASHES)]);
            $changed['active']++;
            if (count(array_filter($desired, static fn ($block) => ($block['keterangan'] ?? '') === 'Video pembelajaran terkait'))) $changed['video']++;
        }
    }
});
echo json_encode(['dry_run'=>$dryRun, 'changed'=>$changed, 'materials'=>DB::table('materials')->count()]), PHP_EOL;
