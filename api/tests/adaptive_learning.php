<?php

use App\Models\User;
use App\Services\AdaptiveLearning;
use Illuminate\Contracts\Http\Kernel;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Auth;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Http;

require __DIR__.'/../vendor/autoload.php';
$app = require __DIR__.'/../bootstrap/app.php';
$app->booting(fn () => config(['cache.default' => 'array', 'cache.limiter' => 'array']));
$kernel = $app->make(Kernel::class);
$kernel->bootstrap();
if (getenv('BACATEPAT_INTEGRATION_TEST') !== '1' || !str_contains(DB::connection()->getDatabaseName(), '_qa_')) {
    throw new RuntimeException('Isolated QA database required.');
}
config(['learning_audio.enabled' => false, 'services.learning_ai.key' => null]);
Http::preventStrayRequests();
$checks = 0;
$check = function ($condition, string $message) use (&$checks) {
    if (! $condition) throw new RuntimeException($message);
    $checks++;
};
DB::beginTransaction();
try {
    $users = [];
    foreach (['teacher', 'other', 'student'] as $role) {
        $id = DB::table('users')->insertGetId(['name' => 'QA '.$role, 'username' => 'qa.adaptive.'.$role,
            'password_hash' => Hash::make('QA-only-password'), 'role' => $role === 'student' ? 'siswa' : 'guru']);
        $users[$role] = User::findOrFail($id);
    }
    $class = DB::table('classes')->insertGetId(['teacher_id' => $users['teacher']->id,
        'name' => 'QA Adaptive A', 'grade' => 1, 'school_year' => '2026/2027']);
    $otherClass = DB::table('classes')->insertGetId(['teacher_id' => $users['other']->id,
        'name' => 'QA Adaptive B', 'grade' => 1, 'school_year' => '2026/2027']);
    $student = DB::table('students')->insertGetId(['user_id' => $users['student']->id,
        'current_class_id' => $class, 'guardian_name' => 'QA Wali']);
    $materials = [];
    foreach ([['huruf', 1, 'active'], ['huruf', 1, 'active'], ['huruf', 1, 'draft'], ['kata', 1, 'active']] as [$aspect, $level, $status]) {
        $materials[] = DB::table('materials')->insertGetId(['teacher_id' => $users['teacher']->id,
            'aspect_code' => $aspect, 'level' => $level, 'title' => 'QA '.$aspect.' '.count($materials),
            'content' => 'Bacaan QA', 'status' => $status]);
    }
    $otherMaterial = DB::table('materials')->insertGetId(['teacher_id' => $users['other']->id,
        'aspect_code' => 'huruf', 'level' => 1, 'title' => 'QA hidden', 'content' => 'Rahasia', 'status' => 'active']);
    DB::table('material_classes')->insert(['material_id' => $materials[3], 'class_id' => $otherClass]);
    $tokens = [];
    foreach ($users as $key => $user) $tokens[$key] = $user->createToken('qa-adaptive')->plainTextToken;
    $call = function ($who, $method, $url, $body = [], $expected = 200) use ($kernel, $tokens, $check) {
        Auth::forgetGuards();
        $response = $kernel->handle(Request::create('/api/v1/'.$url, $method, $body, [], [],
            ['HTTP_ACCEPT' => 'application/json', 'HTTP_AUTHORIZATION' => 'Bearer '.$tokens[$who]]));
        $check($response->getStatusCode() === $expected, "$method $url returned {$response->getStatusCode()}, expected $expected");
        return json_decode($response->getContent(), true);
    };
    $initial = $call('student', 'GET', 'siswa/adaptif')['data'];
    $check($initial['aspects']['huruf']['status'] === 'belum_dinilai', 'Cold start must not invent mastery.');
    $check(in_array($initial['recommendation']['material_id'], array_slice($materials, 0, 2), true), 'Cold start must select active authorized material.');
    DB::table('material_completions')->insert(['material_id' => $materials[0], 'student_id' => $student, 'completed_at' => now()]);
    $afterReading = $call('student', 'GET', 'siswa/adaptif')['data'];
    $check($afterReading['aspects']['huruf']['status'] === 'belum_dinilai', 'Reading completion is not mastery evidence.');
    $check($afterReading['recommendation']['material_id'] === $materials[1], 'Completion should favor another suitable material.');
    DB::table('practice_attempts')->insert(['student_id' => $student, 'class_id' => $class,
        'material_id' => $materials[0], 'material_title_snapshot' => 'QA pending', 'aspect_code' => 'huruf',
        'level_snapshot' => 1, 'attempt_number' => 1, 'status' => 'waiting_teacher', 'started_at' => now()]);
    $waiting = $call('student', 'GET', 'siswa/adaptif')['data']['aspects']['huruf'];
    $check($waiting['status'] === 'menunggu_penilaian' && $waiting['guidance_score'] === null, 'Pending is distinct from zero.');
    $check(AdaptiveLearning::band(0, true) === 'perlu_pendampingan', '0% is a valid score.');
    $check(AdaptiveLearning::band(100, false) === 'data_belum_cukup', 'One perfect attempt is insufficient.');
    $check(AdaptiveLearning::band(null, false, true) === 'menunggu_penilaian', 'Pending is not zero.');
    $check(AdaptiveLearning::focus([
        'huruf' => ['sufficient' => false, 'guidance_score' => null],
        'suku_kata' => ['sufficient' => true, 'guidance_score' => 72],
        'kata' => ['sufficient' => true, 'guidance_score' => 31],
    ]) === 'kata', 'Weak graded aspect must take priority over an unevaluated aspect.');
    $check(AdaptiveLearning::focus([
        'huruf' => ['sufficient' => true, 'guidance_score' => 92],
        'suku_kata' => ['sufficient' => false, 'guidance_score' => null],
    ]) === 'suku_kata', 'After strong evidence, select the first unevaluated aspect.');
    foreach ([39 => 'perlu_pendampingan', 40 => 'perlu_latihan', 59 => 'perlu_latihan',
        60 => 'sedang_berkembang', 79 => 'sedang_berkembang', 80 => 'sudah_baik',
        89 => 'sudah_baik', 90 => 'sangat_baik'] as $score => $expected) {
        $check(AdaptiveLearning::band($score, true) === $expected, 'Wrong band '.$score);
    }
    $add = function ($material, $score, $time) use ($student, $class) {
        $id = DB::table('practice_attempts')->insertGetId(['student_id' => $student, 'class_id' => $class,
            'material_id' => $material, 'material_title_snapshot' => 'QA practice', 'aspect_code' => 'huruf',
            'level_snapshot' => 1, 'attempt_number' => 1, 'status' => 'completed', 'score' => $score,
            'started_at' => $time, 'finished_at' => $time]);
        DB::table('mastery_history')->insert(['student_id' => $student, 'class_id' => $class,
            'aspect_code' => 'huruf', 'observed_level' => 1, 'score' => $score,
            'mastery_status' => 'practicing', 'source_type' => 'practice',
            'practice_attempt_id' => $id, 'reason' => 'QA scored attempt', 'recorded_at' => $time]);
        return $id;
    };
    $add($materials[0], 100, now()->subDays(3));
    $one = $call('student', 'GET', 'siswa/adaptif')['data']['aspects']['huruf'];
    $check((float) $one['latest_score'] === 100.0 && $one['guidance_score'] === null, 'One perfect score must remain visible without mastery.');
    $add($materials[0], 0, now()->subDays(2));
    $add($materials[0], 0, now()->subDay());
    $add($materials[0], 0, now());
    $repeated = $call('student', 'GET', 'siswa/adaptif')['data']['aspects']['huruf'];
    $check(! $repeated['sufficient'] && $repeated['evidence_count'] === 2, 'Same easy material must not inflate evidence.');
    $mixedAttempt = $add($materials[1], 30, now()->addSecond());
    $mixed = $call('student', 'GET', 'siswa/adaptif')['data']['aspects']['huruf'];
    $check($mixed['sufficient'] && $mixed['status'] === 'perlu_pendampingan', 'Distinct low results should prompt support.');
    $check(count(\App\Services\QuestionAssessment::TYPES) === 8, 'All eight question types must remain supported.');
    foreach (\App\Services\QuestionAssessment::TYPES as $type) {
        $check(\App\Services\AdaptiveMistakeReview::skill('huruf', $type,
            'Huruf apa yang mengawali kata dadu?', 'Menemukan huruf pertama pada kata yang akrab.')['code'] === 'huruf_awal',
            'Skill mapping must understand the shared metadata for '.$type);
    }
    $check(\App\Services\AdaptiveMistakeReview::skill('huruf', 'multiple_choice',
        'Huruf apa yang mengawali kata dadu?', null) === null, 'Missing objectives must not infer a skill.');
    DB::table('materials')->where('id', $materials[1])->update(['objectives' => 'Menemukan huruf pertama pada kata yang akrab.']);
    $question = DB::table('questions')->insertGetId(['teacher_id' => $users['teacher']->id,
        'material_id' => $materials[1], 'aspect_code' => 'huruf', 'level' => 1,
        'question_type' => 'multiple_choice', 'usage_scope' => 'practice',
        'prompt' => 'Huruf apa yang mengawali kata dadu?', 'review_status' => 'approved']);
    DB::table('practice_attempt_answers')->insert(['practice_attempt_id' => $mixedAttempt,
        'question_id' => $question, 'aspect_code' => 'huruf', 'level_snapshot' => 1,
        'question_type' => 'multiple_choice', 'prompt_snapshot' => 'Huruf apa yang mengawali kata dadu?',
        'selected_answer' => 'b', 'correct_answer_snapshot' => 'd', 'score' => 0,
        'answered_at' => now()]);
    $review = $call('student', 'GET', 'siswa/adaptif')['data'];
    $check($review['mistake_review']['items'][0]['skill'] === 'huruf_awal'
        && $review['mistake_review']['items'][0]['material_id'] === $materials[1],
        'Finalized wrong answer and matching objective should yield a scoped skill review.');
    $check($review['mistake_review']['items'][0]['practice_available'] === true,
        'Approved practice matching material, level and owner should be linked.');
    DB::table('questions')->where('id', $question)->update(['level' => 2]);
    $check($call('student', 'GET', 'siswa/adaptif')['data']['mistake_review']['items'][0]['practice_available'] === false,
        'Wrong-level questions must not suggest a practice route.');
    DB::table('questions')->where('id', $question)->update(['level' => 1, 'question_type' => 'oral_reading']);
    $check($call('student', 'GET', 'siswa/adaptif')['data']['mistake_review']['items'][0]['practice_available'] === false,
        'Without guardian consent, oral-only practice must not be suggested.');
    DB::table('questions')->where('id', $question)->update(['question_type' => 'multiple_choice']);
    $check(!str_contains(json_encode($review), 'correct_answer_snapshot')
        && !str_contains(json_encode($review), 'Huruf apa yang mengawali'),
        'Adaptive response must not expose question text or answer keys.');
    DB::table('questions')->where('id', $question)->update(['prompt' => 'Question changed after assessment']);
    $changed = $call('student', 'GET', 'siswa/adaptif')['data']['mistake_review']['items'][0];
    $check($changed['skill'] === null, 'Edited question must not inherit a skill from stale metadata.');
    DB::table('questions')->where('id', $question)->update(['prompt' => 'Huruf apa yang mengawali kata dadu?']);
    $assignment = DB::table('assignments')->insertGetId(['teacher_id' => $users['teacher']->id,
        'class_id' => $class, 'title' => 'QA review restriction']);
    DB::table('practice_attempts')->where('id', $mixedAttempt)->update(['assignment_id' => $assignment]);
    $hidden = $call('student', 'GET', 'siswa/adaptif')['data']['mistake_review'];
    $check($hidden['items'] === [], 'Unpublished assignment answers must be excluded.');
    DB::table('practice_attempts')->where('id', $mixedAttempt)->update(['assessment_published_at' => now()]);
    $check(count($call('student', 'GET', 'siswa/adaptif')['data']['mistake_review']['items']) === 1,
        'Published assignment answers may enter the review.');
    $call('other', 'GET', 'guru/siswa/'.$student.'/adaptif', [], 404);
    $call('student', 'GET', 'guru/siswa/'.$student.'/adaptif', [], 403);
    $call('teacher', 'PUT', 'guru/siswa/'.$student.'/rekomendasi',
        ['materi_id' => $materials[2], 'alasan' => 'QA'], 404);
    $call('teacher', 'PUT', 'guru/siswa/'.$student.'/rekomendasi',
        ['materi_id' => $materials[3], 'alasan' => 'QA'], 404);
    $call('teacher', 'PUT', 'guru/siswa/'.$student.'/rekomendasi',
        ['materi_id' => $materials[1], 'alasan' => 'Pilihan Guru']);
    $override = $call('student', 'GET', 'siswa/adaptif')['data']['recommendation'];
    $check($override['source'] === 'teacher' && $override['material_id'] === $materials[1], 'Teacher choice must take priority.');
    $teacherView = $call('teacher', 'GET', 'guru/siswa/'.$student.'/adaptif')['data'];
    $check($teacherView['recommendation'] === $call('student', 'GET', 'siswa/adaptif')['data']['recommendation'], 'Web and mobile share one response.');
    DB::table('mastery_history')->where('student_id', $student)->delete();
    DB::table('practice_attempts')->where('student_id', $student)->delete();
    $add($materials[0], 90, now()->subDays(3));
    $add($materials[1], 95, now()->subDays(2));
    $add($materials[0], 100, now()->subDay());
    $strong = $call('student', 'GET', 'siswa/adaptif')['data']['aspects']['huruf'];
    $check($strong['status'] === 'sangat_baik' && $strong['sufficient'], 'Three varied strong results support a high band.');
    DB::table('mastery_history')->where('student_id', $student)->delete();
    DB::table('practice_attempts')->where('student_id', $student)->delete();
    $add($materials[0], 90, now()->subDays(4));
    $add($materials[1], 90, now()->subDays(3));
    $add($materials[0], 40, now()->subDays(2));
    $add($materials[1], 30, now()->subDay());
    $declining = $call('student', 'GET', 'siswa/adaptif')['data']['aspects']['huruf'];
    $check($declining['trend'] === 'declining', 'Recent decline must be detected from graded results.');
    DB::table('material_classes')->where('material_id', $materials[3])->delete();
    DB::table('materials')->whereIn('id', array_slice($materials, 0, 2))->update(['status' => 'archived']);
    $fallback = $call('student', 'GET', 'siswa/adaptif')['data'];
    $check($fallback['recommendation']['material_id'] === $materials[3]
        && $fallback['recommendation']['reason_code'] === 'available_foundation',
        'When focus material is unavailable, choose another authorized active foundation.');
    DB::table('materials')->whereIn('id', $materials)->update(['status' => 'archived']);
    $unavailable = $call('student', 'GET', 'siswa/adaptif')['data'];
    $check($unavailable['recommendation'] === null, 'Archived and inaccessible materials must not be recommended.');
    DB::flushQueryLog();
    DB::enableQueryLog();
    $call('student', 'GET', 'siswa/adaptif');
    $queryCount = count(DB::getQueryLog());
    DB::disableQueryLog();
    $check($queryCount <= 30, "Adaptive endpoint used $queryCount queries; expected at most 30.");
    echo "PASS $checks; FAIL 0\n";
} finally {
    DB::rollBack();
    Auth::forgetGuards();
}
