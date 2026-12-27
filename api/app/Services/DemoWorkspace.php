<?php

namespace App\Services;

use App\Models\User;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Str;

class DemoWorkspace
{
    public function sessionFor(int $userId): ?object
    {
        return DB::table('demo_sessions')->where('teacher_user_id', $userId)
            ->orWhere('student_user_id', $userId)->first();
    }

    public function start(string $role): array
    {
        abort_unless(config('demo.enabled'), 503, 'Mode demo belum tersedia.');
        abort_unless(in_array($role, ['guru', 'siswa'], true), 422);
        // This lock protects only the short capacity reservation transaction, not fixture seeding.
        $locked = DB::selectOne("SELECT GET_LOCK('bacatepat_demo_create', 20) AS acquired");
        abort_unless((int) ($locked->acquired ?? 0) === 1, 503, 'Ruang demo sedang disiapkan. Coba lagi.');
        $sessionId = (string) Str::uuid();
        $suffix = Str::lower(Str::random(18));
        $expiresAt = now()->addMinutes(config('demo.ttl_minutes'));
        $unusablePasswordHash = Hash::make(Str::random(64));
        try {
            abort_if(DB::table('demo_sessions')->where('expires_at', '>', now())->count() >= config('demo.max_active_sessions'),
                503, 'Ruang demo sedang penuh. Coba lagi nanti.');
            [$teacher, $studentUser, $student, $classes, $studentsByClass] = DB::transaction(function () use (
                $role, $sessionId, $suffix, $expiresAt, $unusablePasswordHash,
            ) {
                // Reserve capacity atomically, then release the global lock before
                // building the independent workspace so concurrent demos can seed safely.
                $teacher = DB::table('users')->insertGetId([
                    'name' => 'Maya Puspita', 'username' => 'public-demo-g-'.$suffix,
                    'password_hash' => $unusablePasswordHash, 'role' => 'guru', 'status' => 'aktif',
                ]);
                $studentUser = DB::table('users')->insertGetId([
                    'name' => 'Alya Putri', 'username' => 'public-demo-s-'.$suffix,
                    'password_hash' => $unusablePasswordHash, 'role' => 'siswa', 'status' => 'aktif',
                ]);
                $classes = [];
                foreach ([1 => 'Kelas 1A', 2 => 'Kelas 2A', 3 => 'Kelas 3A'] as $grade => $name) {
                    $classes[$grade] = DB::table('classes')->insertGetId([
                        'teacher_id' => $teacher, 'name' => $name, 'grade' => $grade,
                        'school_year' => now()->year.'/'.(now()->year + 1),
                    ]);
                }
                $student = DB::table('students')->insertGetId([
                    'user_id' => $studentUser, 'current_class_id' => $classes[1],
                    'guardian_name' => 'Dewi Putri', 'parent_consent' => 0, 'ai_consent' => 0,
                ]);
                DB::table('student_class_memberships')->insert([
                    'student_id' => $student, 'class_id' => $classes[1], 'started_at' => now()->startOfYear(),
                    'recorded_by_teacher_id' => $teacher,
                ]);
                DB::table('demo_sessions')->insert([
                    'id' => $sessionId, 'role' => $role, 'teacher_user_id' => $teacher,
                    'student_user_id' => $studentUser,
                    'expires_at' => $expiresAt,
                    'created_at' => now(), 'updated_at' => now(),
                ]);
                $roster = [
                    ['Alya Putri', 1, 'Dewi Putri'], ['Rafi Pratama', 1, 'Rina Pratama'],
                    ['Nadia Safira', 1, 'Sari Safira'], ['Bima Aditya', 1, 'Lina Aditya'],
                    ['Naila Ramadhani', 1, 'Mira Ramadhani'], ['Dimas Saputra', 2, 'Tika Saputra'],
                    ['Zahra Maharani', 2, 'Dina Maharani'], ['Fajar Nugraha', 2, 'Ratih Nugraha'],
                    ['Intan Permata', 2, 'Lestari Permata'], ['Rizky Maulana', 2, 'Nita Maulana'],
                    ['Aisyah Zahra', 3, 'Ayu Zahra'], ['Farhan Akbar', 3, 'Wulan Akbar'],
                    ['Citra Lestari', 3, 'Maya Lestari'], ['Bagas Wicaksono', 3, 'Sinta Wicaksono'],
                    ['Salsa Amelia', 3, 'Rani Amelia'],
                ];
                $studentsByClass = [1 => [$student], 2 => [], 3 => []];
                $rosterUsers = [];
                foreach (array_slice($roster, 1) as $index => [$name]) $rosterUsers[] = [
                    'name' => $name, 'username' => 'public-demo-s-'.$suffix.'-'.($index + 2),
                    'password_hash' => $unusablePasswordHash, 'role' => 'siswa', 'status' => 'aktif',
                ];
                DB::table('users')->insert($rosterUsers);
                $rosterUserByName = DB::table('users')->whereIn('username', array_column($rosterUsers, 'username'))
                    ->get(['id', 'username'])->keyBy('username');
                $rosterProfiles = [];
                foreach (array_slice($roster, 1) as $index => [$name, $grade, $guardian]) {
                    $userId = (int) $rosterUserByName->get($rosterUsers[$index]['username'])->id;
                    $rosterProfiles[] = ['user_id' => $userId, 'current_class_id' => $classes[$grade],
                        'guardian_name' => $guardian, 'parent_consent' => 0, 'ai_consent' => 0,
                        'teacher_support_required' => in_array($name, ['Bima Aditya', 'Dimas Saputra', 'Farhan Akbar'], true)];
                }
                DB::table('students')->insert($rosterProfiles);
                $rosterStudentByUser = DB::table('students')->whereIn('user_id', array_column($rosterProfiles, 'user_id'))
                    ->get(['id', 'user_id'])->keyBy('user_id');
                $memberships = [];
                foreach (array_slice($roster, 1) as $index => [$name, $grade]) {
                    $studentId = (int) $rosterStudentByUser->get($rosterProfiles[$index]['user_id'])->id;
                    $memberships[] = ['student_id' => $studentId, 'class_id' => $classes[$grade],
                        'started_at' => now()->startOfYear(), 'recorded_by_teacher_id' => $teacher];
                    $studentsByClass[$grade][] = $studentId;
                }
                DB::table('student_class_memberships')->insert($memberships);
                return [$teacher, $studentUser, $student, $classes, $studentsByClass];
            });
        } finally {
            DB::select("SELECT RELEASE_LOCK('bacatepat_demo_create')");
        }

        try {
            // Demo fixtures are isolated per session. Retry only bounded InnoDB
            // serialization/deadlock failures; never retry validation or capacity errors.
            for ($attempt = 1; ; $attempt++) {
                try {
                    DB::transaction(fn () => $this->seed($teacher, $student, $classes, $studentsByClass, $role === 'guru'), 1);
                    break;
                } catch (\Illuminate\Database\QueryException $failure) {
                    $state = $failure->errorInfo[0] ?? $failure->getCode();
                    $driverCode = (int) ($failure->errorInfo[1] ?? 0);
                    $retryable = $state === '40001' || $driverCode === 1213;
                    if (! $retryable || $attempt >= 6) throw $failure;
                    usleep(($attempt * 40_000) + random_int(10_000, 90_000));
                }
            }
                $user = User::findOrFail($role === 'guru' ? $teacher : $studentUser);
                $token = $user->createToken('BACATEPAT Demo Website', ['demo'], now()->addMinutes(config('demo.ttl_minutes')));
            return ['token' => $token->plainTextToken, 'user' => $user, 'expires_at' => $expiresAt];
        } catch (\Throwable $failure) {
            $session = DB::table('demo_sessions')->where('id', $sessionId)->first();
            if ($session) {
                try { $this->purge($session); }
                catch (\Throwable $cleanupFailure) { report($cleanupFailure); }
            }
            throw $failure;
        }
    }

    private function seed(int $teacher, int $student, array $classes, array $studentsByClass, bool $includeStudio): void
    {
        app(DemoExhibitionSeeder::class)->seed($teacher, $student, $classes, $studentsByClass, $includeStudio);
    }
    public function cleanup(int $limit = 20): int
    {
        $sessions = DB::table('demo_sessions')->where('expires_at', '<=', now())
            ->orderBy('expires_at')->limit($limit)->get();
        foreach ($sessions as $session) $this->purge($session);
        return $sessions->count();
    }

    public function purge(object $session): void
    {
        DB::transaction(function () use ($session) {
            $row = DB::table('demo_sessions')->where('id', $session->id)->lockForUpdate()->first();
            if (! $row) return;
            $teacher = (int) $row->teacher_user_id;
            abort_unless(DB::table('users')->where('id', $teacher)->where('username', 'like', 'public-demo-g-%')->exists()
                && DB::table('users')->where('id', $row->student_user_id)->where('username', 'like', 'public-demo-s-%')->exists(),
                409, 'Identitas ruang demo tidak sesuai; pembersihan dihentikan.');
            $classIds = DB::table('classes')->where('teacher_id', $teacher)->pluck('id');
            $suffix = substr(DB::table('users')->where('id', $teacher)->value('username'), strlen('public-demo-g-'));
            $studentUserIds = DB::table('users')->where('id', $row->student_user_id)
                ->orWhere('username', 'like', 'public-demo-s-'.$suffix.'-%')->pluck('id');
            $studentIds = DB::table('students')->whereIn('user_id', $studentUserIds)->pluck('id');
            $materialIds = DB::table('materials')->where('teacher_id', $teacher)->pluck('id');
            $questionIds = DB::table('questions')->where('teacher_id', $teacher)->pluck('id');
            $practiceIds = DB::table('practice_attempts')->whereIn('student_id', $studentIds)->pluck('id');
            $diagnosticIds = DB::table('diagnostic_attempts')->whereIn('student_id', $studentIds)->pluck('id');
            $testIds = DB::table('diagnostic_tests')->where('teacher_id', $teacher)->pluck('id');
            $recordingIds = DB::table('voice_recordings')->whereIn('student_id', $studentIds)->pluck('id');
            abort_if($recordingIds->isNotEmpty(), 409, 'Rekaman demo memerlukan pemeriksaan retensi sebelum pembersihan.');
            $evalIds = DB::table('audio_evaluations')->whereIn('recording_id', $recordingIds)->pluck('id');
            DB::table('support_followups')->whereIn('teacher_id', [$teacher])->delete();
            DB::table('mastery_history')->whereIn('student_id', $studentIds)->delete();
            DB::table('recommendations')->whereIn('student_id', $studentIds)->delete();
            DB::table('material_gaps')->whereIn('student_id', $studentIds)->delete();
            DB::table('material_completions')->whereIn('student_id', $studentIds)->delete();
            DB::table('audio_evaluation_revisions')->whereIn('evaluation_id', $evalIds)->delete();
            DB::table('audio_evaluations')->whereIn('recording_id', $recordingIds)->delete();
            DB::table('practice_answer_options')->whereIn('practice_answer_id',
                DB::table('practice_attempt_answers')->whereIn('practice_attempt_id', $practiceIds)->pluck('id'))->delete();
            DB::table('practice_attempt_answers')->whereIn('practice_attempt_id', $practiceIds)->delete();
            DB::table('practice_attempts')->whereIn('id', $practiceIds)->delete();
            DB::table('diagnostic_answer_options')->whereIn('diagnostic_answer_id',
                DB::table('diagnostic_attempt_answers')->whereIn('diagnostic_attempt_id', $diagnosticIds)->pluck('id'))->delete();
            DB::table('diagnostic_attempt_answers')->whereIn('diagnostic_attempt_id', $diagnosticIds)->delete();
            DB::table('diagnostic_attempts')->whereIn('id', $diagnosticIds)->delete();
            DB::table('diagnostic_test_questions')->whereIn('diagnostic_test_id', $testIds)->delete();
            DB::table('diagnostic_tests')->whereIn('id', $testIds)->delete();
            $assignmentIds = DB::table('assignments')->where('teacher_id', $teacher)->pluck('id');
            DB::table('assignment_questions')->whereIn('assignment_id', $assignmentIds)->delete();
            DB::table('assignment_students')->whereIn('assignment_id', $assignmentIds)->delete();
            DB::table('assignments')->whereIn('id', $assignmentIds)->delete();
            DB::table('question_options')->whereIn('question_id', $questionIds)->delete();
            DB::table('questions')->whereIn('id', $questionIds)->delete();
            DB::table('learning_attachments')->where('teacher_id', $teacher)->delete();
            DB::table('material_classes')->whereIn('material_id', $materialIds)->delete();
            DB::table('materials')->whereIn('id', $materialIds)->delete();
            DB::table('student_consent_events')->whereIn('student_id', $studentIds)->delete();
            DB::table('student_class_memberships')->whereIn('student_id', $studentIds)->delete();
            DB::table('students')->whereIn('id', $studentIds)->delete();
            DB::table('classes')->whereIn('id', $classIds)->delete();
            DB::table('ai_draft_requests')->where('teacher_id', $teacher)->delete();
            DB::table('personal_access_tokens')->where('tokenable_type', User::class)
                ->whereIn('tokenable_id', $studentUserIds->push($teacher))->delete();
            DB::table('demo_sessions')->where('id', $row->id)->delete();
            DB::table('users')->whereIn('id', $studentUserIds)->delete();
        });
    }
}
