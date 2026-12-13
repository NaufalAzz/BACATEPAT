<?php

use App\Http\Controllers\AssignmentController;
use App\Models\User;
use App\Services\TeacherAssignments;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

require __DIR__.'/../vendor/autoload.php';
$app = require __DIR__.'/../bootstrap/app.php';
$app->make(Illuminate\Contracts\Console\Kernel::class)->bootstrap();

if (getenv('BACATEPAT_INTEGRATION_TEST') !== '1' || !str_contains(DB::connection()->getDatabaseName(), '_qa_')) {
    throw new RuntimeException('Isolated QA database required.');
}

$class = DB::table('classes as c')->join('students as s', 's.current_class_id', '=', 'c.id')
    ->where('s.status', 'aktif')->first(['c.id', 'c.teacher_id', 's.user_id']);
if (!$class) {
    throw new RuntimeException('QA class with an active student required.');
}
$teacher = User::findOrFail($class->teacher_id);
$student = User::findOrFail($class->user_id);
$controller = new AssignmentController();
$service = new TeacherAssignments();
$queryCount = 0;
$measuring = false;
DB::listen(function () use (&$queryCount, &$measuring) {
    if ($measuring) $queryCount++;
});

DB::beginTransaction();
try {
    $ids = [];
    foreach (range(1, 5) as $number) {
        $ids[] = DB::table('assignments')->insertGetId([
            'teacher_id' => $teacher->id, 'class_id' => $class->id,
            'title' => "QA performance $number", 'status' => 'active',
            'created_at' => now(), 'updated_at' => now(),
        ]);
    }
    $studentId = DB::table('students')->where('user_id', $student->id)->value('id');
    $latestId = null;
    foreach (range(1, 2) as $number) {
        $latestId = DB::table('practice_attempts')->insertGetId([
            'student_id' => $studentId, 'class_id' => $class->id,
            'assignment_id' => $ids[0], 'material_title_snapshot' => 'QA performance',
            'aspect_code' => 'kata', 'level_snapshot' => 1, 'attempt_number' => $number,
            'started_at' => now(), 'question_count' => 0, 'correct_count' => 0,
            'status' => 'completed', 'score' => $number * 10,
        ]);
    }
    foreach (['teacher' => $teacher, 'student' => $student] as $role => $user) {
        $request = Request::create('/api/v1/'.($role === 'teacher' ? 'guru' : 'siswa').'/tugas', 'GET');
        $request->setUserResolver(fn () => $user);
        $samples = [];
        foreach (range(1, 3) as $run) {
            $queryCount = 0;
            $measuring = true;
            $start = hrtime(true);
            $rows = $controller->index($request, $service);
            $milliseconds = (hrtime(true) - $start) / 1e6;
            $measuring = false;
            $found = collect($rows->items())->whereIn('id', $ids);
            if ($found->count() !== 5 || $found->contains(fn ($row) => $row->question_count !== 0 || $row->teacher_name !== $teacher->name)) {
                throw new RuntimeException("Incorrect $role assignment list");
            }
            if ($role === 'student') {
                $first = $found->firstWhere('id', $ids[0]);
                if ($first->used_attempts !== 2 || $first->latest_attempt?->id !== $latestId || (float) $first->latest_attempt->score !== 20.0 ||
                    $found->where('id', '!=', $ids[0])->contains(fn ($row) => $row->used_attempts !== 0 || $row->latest_attempt !== null)) {
                    throw new RuntimeException('Incorrect student attempt details');
                }
            }
            $samples[] = round($milliseconds, 2);
        }
        echo strtoupper($role).' rows='.$rows->count().' queries='.$queryCount.' times_ms='.implode(',', $samples).PHP_EOL;
    }
} finally {
    DB::rollBack();
}
