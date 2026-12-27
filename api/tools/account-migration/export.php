<?php

declare(strict_types=1);

use Illuminate\Contracts\Console\Kernel;
use Illuminate\Support\Facades\DB;

require __DIR__.'/../../vendor/autoload.php';
$app = require __DIR__.'/../../bootstrap/app.php';
$app->make(Kernel::class)->bootstrap();

$teacher = DB::table('users')->where('username', 'rina.marlina')->first();
$studentUser = DB::table('users')->where('username', 'naufal')->first();
if (!$teacher || $teacher->role !== 'guru' || !$studentUser || $studentUser->role !== 'siswa') {
    throw new RuntimeException('Expected teacher/student accounts are missing or have an unexpected role.');
}
$student = DB::table('students')->where('user_id', $studentUser->id)->first();
if (!$student) throw new RuntimeException('The selected student has no student profile.');

$ids = [
    'users' => [$teacher->id, $studentUser->id],
    'classes' => DB::table('classes')->where('teacher_id', $teacher->id)->pluck('id')->all(),
    'students' => [$student->id],
    'materials' => DB::table('materials')->where('teacher_id', $teacher->id)->pluck('id')->all(),
    'questions' => DB::table('questions')->where('teacher_id', $teacher->id)->pluck('id')->all(),
    'assignments' => DB::table('assignments')->where('teacher_id', $teacher->id)->pluck('id')->all(),
    'diagnostic_tests' => DB::table('diagnostic_tests')->where('teacher_id', $teacher->id)->pluck('id')->all(),
    'practice_attempts' => DB::table('practice_attempts')->where('student_id', $student->id)->pluck('id')->all(),
    'diagnostic_attempts' => DB::table('diagnostic_attempts')->where('student_id', $student->id)->pluck('id')->all(),
    'voice_recordings' => DB::table('voice_recordings')->where('student_id', $student->id)->pluck('id')->all(),
    'learning_attachments' => DB::table('learning_attachments')->where('teacher_id', $teacher->id)->pluck('id')->all(),
    'material_completions' => DB::table('material_completions')->where('student_id', $student->id)->whereIn('material_id', DB::table('materials')->where('teacher_id', $teacher->id)->select('id'))->get(['material_id'])->pluck('material_id')->all(),
];
$tableRows = [];
$put = static function (string $table, iterable $rows) use (&$tableRows): void {
    $tableRows[$table] = array_map(static fn ($row) => (array) $row, iterator_to_array((static function () use ($rows) { foreach ($rows as $row) yield $row; })()));
};
$put('users', DB::table('users')->whereIn('id', $ids['users'])->get()->map(function ($row) {
    unset($row->password_hash, $row->last_login_at);
    return $row;
}));
$put('classes', DB::table('classes')->whereIn('id', $ids['classes'])->get());
$put('students', DB::table('students')->whereIn('id', $ids['students'])->get());
$put('student_class_memberships', DB::table('student_class_memberships')->where('student_id', $student->id)->whereIn('class_id', $ids['classes'])->get());
$put('materials', DB::table('materials')->whereIn('id', $ids['materials'])->get());
$put('material_classes', DB::table('material_classes')->whereIn('material_id', $ids['materials'])->whereIn('class_id', $ids['classes'])->get());
$put('questions', DB::table('questions')->whereIn('id', $ids['questions'])->get());
$put('question_options', DB::table('question_options')->whereIn('question_id', $ids['questions'])->orderBy('question_id')->orderBy('position')->get());
$put('assignments', DB::table('assignments')->whereIn('id', $ids['assignments'])->get());
$put('assignment_students', DB::table('assignment_students')->whereIn('assignment_id', $ids['assignments'])->where('student_id', $student->id)->get());
$put('assignment_questions', DB::table('assignment_questions')->whereIn('assignment_id', $ids['assignments'])->get());
$put('diagnostic_tests', DB::table('diagnostic_tests')->whereIn('id', $ids['diagnostic_tests'])->get());
$put('diagnostic_test_questions', DB::table('diagnostic_test_questions')->whereIn('diagnostic_test_id', $ids['diagnostic_tests'])->get());
$put('practice_attempts', DB::table('practice_attempts')->whereIn('id', $ids['practice_attempts'])->get());
$put('practice_attempt_answers', DB::table('practice_attempt_answers')->whereIn('practice_attempt_id', $ids['practice_attempts'])->get());
$put('practice_answer_options', DB::table('practice_answer_options')->whereIn('practice_answer_id', DB::table('practice_attempt_answers')->whereIn('practice_attempt_id', $ids['practice_attempts'])->select('id'))->get());
$put('diagnostic_attempts', DB::table('diagnostic_attempts')->whereIn('id', $ids['diagnostic_attempts'])->get());
$put('diagnostic_attempt_answers', DB::table('diagnostic_attempt_answers')->whereIn('diagnostic_attempt_id', $ids['diagnostic_attempts'])->get());
$put('diagnostic_answer_options', DB::table('diagnostic_answer_options')->whereIn('diagnostic_answer_id', DB::table('diagnostic_attempt_answers')->whereIn('diagnostic_attempt_id', $ids['diagnostic_attempts'])->select('id'))->get());
$put('material_completions', DB::table('material_completions')->where('student_id', $student->id)->whereIn('material_id', $ids['materials'])->get());
$put('mastery_history', DB::table('mastery_history')->where('student_id', $student->id)->get());
$put('recommendations', DB::table('recommendations')->where('student_id', $student->id)->get());
$put('material_gaps', DB::table('material_gaps')->where('student_id', $student->id)->get());
$put('voice_recordings', DB::table('voice_recordings')->whereIn('id', $ids['voice_recordings'])->get());
$put('audio_evaluations', DB::table('audio_evaluations')->whereIn('recording_id', $ids['voice_recordings'])->get());
$evalIds = array_column($tableRows['audio_evaluations'], 'id');
$put('audio_evaluation_revisions', DB::table('audio_evaluation_revisions')->whereIn('evaluation_id', $evalIds ?: [-1])->get());
$historyIds = array_column($tableRows['mastery_history'], 'id');
$put('support_followups', DB::table('support_followups')->whereIn('history_id', $historyIds ?: [-1])->where('teacher_id', $teacher->id)->get());
$put('student_consent_events', DB::table('student_consent_events')->where('student_id', $student->id)->get());
$put('learning_attachments', DB::table('learning_attachments')->whereIn('id', $ids['learning_attachments'])->get());

$diskRoot = config('filesystems.disks.local.root');
$files = [];
$addFile = static function (string $table, string|int $rowId, string $column, ?string $relativePath, string $type) use (&$files, $diskRoot): void {
    if (!$relativePath) return;
    if (str_contains($relativePath, '..') || str_starts_with($relativePath, '/') || str_contains($relativePath, '\\')) throw new RuntimeException('Unsafe private media path in selected records.');
    $path = $diskRoot.DIRECTORY_SEPARATOR.str_replace('/', DIRECTORY_SEPARATOR, $relativePath);
    if (!is_file($path)) throw new RuntimeException('A selected private media file is missing; export stopped without changing the source database.');
    $bytes = file_get_contents($path);
    if ($bytes === false) throw new RuntimeException('A selected private media file could not be read.');
    $files[] = ['table' => $table, 'type' => $type, 'source_id' => (string) $rowId, 'column' => $column, 'path' => $relativePath,
        'sha256' => hash('sha256', $bytes), 'size' => strlen($bytes), 'mime' => mime_content_type($path) ?: 'application/octet-stream',
        'data' => base64_encode($bytes)];
};
foreach ($tableRows['learning_attachments'] as $row) $addFile('learning_attachments', $row['id'], 'path', $row['path'] ?? null, 'attachment');
foreach ($tableRows['voice_recordings'] as $row) $addFile('voice_recordings', $row['id'], 'private_storage_path', $row['private_storage_path'] ?? null, 'recording');

$audioIndex = json_decode(file_get_contents(__DIR__.'/../../resources/supertonic/curriculum-index.json'), true, 512, JSON_THROW_ON_ERROR);
$audioProvenance = json_decode(file_get_contents(__DIR__.'/../../resources/supertonic/provenance.json'), true, 512, JSON_THROW_ON_ERROR);
$counts = array_map('count', $tableRows);
$counts['supertonic_references_preserved'] = count($audioIndex['entries'] ?? []);
$counts['private_files'] = count($files);
$counts['private_file_bytes'] = array_sum(array_column($files, 'size'));
$fileDigests = array_map(static fn($f) => [$f['table'],$f['source_id'],$f['column'],$f['sha256'],$f['size']], $files);
$payload = ['schema_version' => 1, 'package_id' => hash('sha256', json_encode([$teacher->username, $studentUser->username, $counts, $tableRows, $fileDigests, $audioIndex], JSON_UNESCAPED_UNICODE | JSON_THROW_ON_ERROR)),
    'accounts' => ['teacher' => ['username' => $teacher->username, 'role' => $teacher->role], 'student' => ['username' => $studentUser->username, 'role' => $studentUser->role]],
    'source_counts' => $counts, 'tables' => $tableRows, 'files' => $files,
    'supertonic' => ['curriculum_index' => $audioIndex, 'provenance' => $audioProvenance]];
$json = json_encode($payload, JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES | JSON_THROW_ON_ERROR);
$output = getenv('BCT_MIGRATION_PAYLOAD_OUT');
if (!$output || !is_dir(dirname($output))) throw new RuntimeException('Set BCT_MIGRATION_PAYLOAD_OUT to a private staging path.');
if (file_put_contents($output, $json, LOCK_EX) !== strlen($json)) throw new RuntimeException('Could not write private staging payload.');
echo json_encode(['package_id' => $payload['package_id'], 'counts' => $counts, 'bytes' => strlen($json)], JSON_UNESCAPED_UNICODE | JSON_THROW_ON_ERROR).PHP_EOL;
