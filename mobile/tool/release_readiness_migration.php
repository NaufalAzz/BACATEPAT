<?php
use Illuminate\Contracts\Console\Kernel;
use Illuminate\Support\Facades\Artisan;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

require __DIR__.'/../../api/vendor/autoload.php';
$app = require __DIR__.'/../../api/bootstrap/app.php';
$app->make(Kernel::class)->bootstrap();
if (getenv('BACATEPAT_INTEGRATION_TEST') !== '1' ||
    DB::connection()->getDatabaseName() !== 'bacatepat_qa_readiness_20261203' ||
    (int) config('database.connections.mysql.port') !== 3308) {
    throw new RuntimeException('Only the isolated readiness clone on port 3308 is permitted.');
}
$path = 'database/migrations/2026_12_03_000001_persist_teacher_support_flag.php';
$digest = function () {
    $tables = [];
    foreach (Schema::getTableListing(DB::connection()->getDatabaseName(), false) as $table) {
        if ($table === 'migrations') continue;
        $rows = DB::table($table)->get()->map(function ($row) {
            $row = (array) $row;
            unset($row['teacher_support_required']);
            ksort($row);
            return json_encode($row, JSON_THROW_ON_ERROR);
        })->all();
        sort($rows);
        $tables[$table] = ['rows' => count($rows), 'sha256' => hash('sha256', implode("\n", $rows))];
    }
    ksort($tables);
    return $tables;
};
switch ($argv[1]) {
    case 'fingerprint':
        echo json_encode($digest(), JSON_PRETTY_PRINT); break;
    case 'prepare':
        $id = DB::table('students')->min('id');
        if (!$id) throw new RuntimeException('Existing student fixtures required.');
        DB::table('students')->where('id', $id)->update(['teacher_support_required' => true]);
        echo json_encode(['supportTrue' => DB::table('students')->where('teacher_support_required', true)->pluck('id')]); break;
    case 'cycle':
        $before = $digest();
        $latest = DB::table('migrations')->orderByDesc('batch')->orderByDesc('id')->first();
        if ($latest->migration !== basename($path, '.php')) throw new RuntimeException('New migration must be last.');
        $down = Artisan::call('migrate:rollback', ['--path' => $path, '--step' => 1, '--force' => true]);
        if ($down || Schema::hasColumn('students', 'teacher_support_required')) throw new RuntimeException('Rollback failed.');
        $preservedAfterDown = $before === $digest();
        $up = Artisan::call('migrate', ['--path' => $path, '--force' => true]);
        if ($up || !Schema::hasColumn('students', 'teacher_support_required')) throw new RuntimeException('Reapply failed.');
        $defaults = DB::table('students')->where('teacher_support_required', '!=', false)->count() === 0;
        echo json_encode(['rollbackPreservesExistingData' => $preservedAfterDown,
            'reapplyPreservesExistingData' => $before === $digest(), 'defaultFalseForExistingRows' => $defaults,
            'rollbackDropsNewFlagValues' => true, 'tables' => count($before)], JSON_PRETTY_PRINT);
        break;
    default: throw new RuntimeException('Unknown action.');
}
