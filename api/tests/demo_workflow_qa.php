<?php

use App\Models\User;
use App\Services\DemoWorkspace;
use Illuminate\Contracts\Http\Kernel;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Artisan;
use Illuminate\Support\Facades\Auth;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Http;

putenv('CACHE_STORE=array');
$_ENV['CACHE_STORE'] = 'array';
$_SERVER['CACHE_STORE'] = 'array';
require __DIR__.'/../vendor/autoload.php';
$app = require __DIR__.'/../bootstrap/app.php';
$app->make(\Illuminate\Contracts\Console\Kernel::class)->bootstrap();
Http::preventStrayRequests();
$qa = 'bacatepat_qa_demo_'.bin2hex(random_bytes(5));
DB::statement("CREATE DATABASE `$qa` CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci");
try {
    config(['database.connections.mysql.database' => $qa, 'cache.default' => 'array',
        'demo.enabled' => true, 'demo.requests_per_minute' => 120, 'services.studio.enabled' => false,
        'services.studio.live_approved' => false, 'services.studio.key' => null,
        'services.learning_ai.key' => null, 'learning_audio.enabled' => false]);
    DB::purge('mysql');
    Artisan::call('migrate', ['--force' => true]);
    $checks = 0;
    $check = function (bool $okay, string $message) use (&$checks) {
        if (! $okay) throw new RuntimeException($message);
        $checks++;
    };
    $testIp = '127.0.0.'.random_int(10, 240);
    $call = function (string $method, string $path, array $body = [], ?string $token = null) use ($app, $testIp): array {
        Auth::forgetGuards();
        $server = ['HTTP_ACCEPT' => 'application/json', 'REMOTE_ADDR' => $testIp];
        if ($token) $server['HTTP_AUTHORIZATION'] = 'Bearer '.$token;
        $request = Request::create('/api/v1/'.$path, $method, $body, [], [], $server);
        $response = $app->make(Kernel::class)->handle($request);
        return [$response->getStatusCode(), json_decode($response->getContent(), true), $response->headers->get('Cache-Control')];
    };
    $sentinelTeacher = DB::table('users')->insertGetId([
        'name' => 'Guru QA Tetap', 'username' => 'qa.demo.sentinel',
        'password_hash' => bcrypt('sentinel-pass-123'), 'role' => 'guru',
    ]);
    $sentinelStudent = DB::table('users')->insertGetId([
        'name' => 'Siswa QA Tetap', 'username' => 'qa.demo.sentinel.student',
        'password_hash' => bcrypt('sentinel-pass-123'), 'role' => 'siswa',
    ]);
    $sentinelClass = DB::table('classes')->insertGetId([
        'teacher_id' => $sentinelTeacher, 'name' => 'Kelas QA Tetap', 'grade' => 1, 'school_year' => '2026/2027',
    ]);
    $sentinelProfile = DB::table('students')->insertGetId([
        'user_id' => $sentinelStudent, 'current_class_id' => $sentinelClass,
        'guardian_name' => 'Wali QA', 'parent_consent' => 1,
    ]);
    $sentinelMaterial = DB::table('materials')->insertGetId([
        'teacher_id' => $sentinelTeacher, 'aspect_code' => 'huruf', 'level' => 1,
        'title' => 'Materi QA dilindungi', 'content' => 'Baca A.', 'status' => 'active',
    ]);
    $sentinelQuestion = DB::table('questions')->insertGetId([
        'teacher_id' => $sentinelTeacher, 'material_id' => $sentinelMaterial,
        'aspect_code' => 'huruf', 'level' => 1, 'question_type' => 'oral_reading',
        'usage_scope' => 'practice', 'prompt' => 'Baca A.', 'target_text' => 'A', 'review_status' => 'approved',
    ]);
    $sentinelAttempt = DB::table('practice_attempts')->insertGetId([
        'student_id' => $sentinelProfile, 'class_id' => $sentinelClass,
        'material_id' => $sentinelMaterial, 'material_title_snapshot' => 'Materi QA dilindungi',
        'aspect_code' => 'huruf', 'level_snapshot' => 1, 'attempt_number' => 1,
        'status' => 'waiting_teacher', 'question_count' => 1, 'correct_count' => 0,
        'started_at' => now(), 'finished_at' => now(),
    ]);
    $sentinelRecording = DB::table('voice_recordings')->insertGetId([
        'student_id' => $sentinelProfile, 'question_id' => $sentinelQuestion,
        'practice_attempt_id' => $sentinelAttempt, 'target_text_snapshot' => 'A',
        'private_storage_path' => 'recordings/qa-unavailable.wav', 'mime_type' => 'audio/wav',
        'size_bytes' => 100, 'duration_seconds' => 2,
        'parent_consent_snapshot' => 1, 'ai_consent_snapshot' => 0,
        'submitted_at' => now(),
    ]);
    // Isolated, non-production source curriculum used to prove demo cloning behavior.
    $curriculumTeacher = DB::table('users')->insertGetId([
        'name' => 'Rina Marlina QA', 'username' => 'rina.marlina',
        'password_hash' => bcrypt('curriculum-source-pass'), 'role' => 'guru',
    ]);
    $curriculum = [];
    $aspectLevels = [
        ['huruf',1],['huruf',2],['suku_kata',1],['suku_kata',2],['kata',1],['kata',2],
        ['kalimat',1],['kalimat',2],['suku_kata',1],['kata',1],['kalimat',1],['huruf',1],
    ];
    foreach ($aspectLevels as $i => [$aspect, $level]) {
        $blocks = [['jenis'=>'text','keterangan'=>'Pahami Dulu','teks'=>'Materi sumber terkurasi untuk '.$aspect.'.']];
        if ($i === 11) $blocks[] = ['jenis'=>'video','url'=>'https://www.youtube-nocookie.com/embed/abcdefghijk','keterangan'=>'Video sumber'];
        if ($i === 11) $blocks[] = ['jenis'=>'animation','animation_type'=>'huruf','steps'=>[['caption'=>'Kenali huruf','parts'=>['A','a'],'focus'=>0,'illustration'=>'apel']]];
        $curriculum[$i] = DB::table('materials')->insertGetId([
            'teacher_id'=>$curriculumTeacher,'aspect_code'=>$aspect,'level'=>$level,
            'title'=>'Kurikulum sumber '.($i+1),'content'=>'Materi sumber untuk dibaca.','description'=>'Contoh sumber terkurasi.',
            'objectives'=>'Mengenali konsep '.$aspect.'.','estimated_minutes'=>8,'content_blocks'=>json_encode($blocks,JSON_UNESCAPED_UNICODE),
            'status'=>'active','created_at'=>now(),'updated_at'=>now(),
        ]);
    }
    $sourceQuestion = 0;
    for ($i=0; $i<25; $i++) {
        $materialIndex = $i % 12;
        [$aspect, $level] = $aspectLevels[$materialIndex];
        $questionId = DB::table('questions')->insertGetId([
            'teacher_id'=>$curriculumTeacher,'material_id'=>$curriculum[$materialIndex],'aspect_code'=>$aspect,'level'=>$level,
            'question_type'=>'multiple_choice','usage_scope'=>'both','prompt'=>'Huruf awal kata apel adalah ...',
            'ai_generated'=>false,'review_status'=>'approved','reviewed_by_teacher_id'=>$curriculumTeacher,'reviewed_at'=>now(),
            'assessment'=>json_encode(['skor_maksimal'=>100]),'created_at'=>now(),'updated_at'=>now(),
        ]);
        foreach (['a','b','d'] as $position=>$option) DB::table('question_options')->insert([
            'question_id'=>$questionId,'position'=>$position+1,'option_text'=>$option,'is_correct'=>$option==='a',
        ]);
        $sourceQuestion++;
    }
    foreach ([[0,'huruf',1,'A'],[4,'kata',1,'buku']] as [$materialIndex,$aspect,$level,$target]) DB::table('questions')->insert([
        'teacher_id'=>$curriculumTeacher,'material_id'=>$curriculum[$materialIndex],'aspect_code'=>$aspect,'level'=>$level,
        'question_type'=>'oral_reading','usage_scope'=>'practice','prompt'=>'Bacalah perlahan.','target_text'=>$target,
        'ai_generated'=>false,'review_status'=>'approved','reviewed_by_teacher_id'=>$curriculumTeacher,'reviewed_at'=>now(),
        'assessment'=>json_encode(['skor_maksimal'=>100]),'created_at'=>now(),'updated_at'=>now(),
    ]);
    [$code, $normal] = $call('POST', 'auth/login', [
        'username' => 'qa.demo.sentinel', 'password' => 'sentinel-pass-123',
        'role' => 'guru', 'device_name' => 'Demo QA',
    ]);
    $check($code === 200 && ($normal['data']['user']['role'] ?? '') === 'guru', 'Normal login regressed.');
    [$code, $normalStudent] = $call('POST', 'auth/login', [
        'username' => 'qa.demo.sentinel.student', 'password' => 'sentinel-pass-123',
        'role' => 'siswa', 'device_name' => 'Demo QA',
    ]);
    $check($code === 200 && ($normalStudent['data']['user']['role'] ?? '') === 'siswa', 'Normal student login regressed.');
    $demoInitQueries = 0;
    $demoQueryTables = [];
    $measuringDemoInit = false;
    $demoInitPhase = 'teacher';
    $demoPhaseQueries = ['teacher' => 0, 'student' => 0];
    DB::listen(function ($query) use (&$demoInitQueries, &$demoQueryTables, &$measuringDemoInit, &$demoInitPhase, &$demoPhaseQueries) {
        if (! $measuringDemoInit) return;
        $demoInitQueries++;
        $demoPhaseQueries[$demoInitPhase]++;
        if (preg_match('/(?:from|into|update|join)\s+`?([a-z][a-z0-9_]*)/i', $query->sql, $match)) {
            $demoQueryTables[$match[1]] = ($demoQueryTables[$match[1]] ?? 0) + 1;
        }
    });
    $demoInitStarted = microtime(true);
    $measuringDemoInit = true;
    $phaseStarted = hrtime(true);
    [$code, $first, $demoCacheHeader] = $call('POST', 'auth/demo/start', ['role' => 'guru']);
    $demoPhaseMs = ['teacher' => round((hrtime(true) - $phaseStarted) / 1e6, 1)];
    $demoInitPhase = 'student';
    $phaseStarted = hrtime(true);
    $check($code === 201 && ($first['data']['user']['demo']['active'] ?? false), 'Teacher demo login failed: '.$code.' '.($first['message'] ?? 'unknown'));
    $check(str_contains($demoCacheHeader ?? '', 'private') && str_contains($demoCacheHeader ?? '', 'no-store'),
        'Authenticated API responses must not be publicly cached.');
    $teacherToken = $first['data']['token'];
    $teacher = $first['data']['user']['id'];
    [$code, $second] = $call('POST', 'auth/demo/start', ['role' => 'siswa']);
    $demoPhaseMs['student'] = round((hrtime(true) - $phaseStarted) / 1e6, 1);
    $measuringDemoInit = false;
    $demoInitMs = round((microtime(true) - $demoInitStarted) * 1000, 1);
    $check($code === 201 && ($second['data']['user']['role'] ?? '') === 'siswa',
        'Student demo login failed: '.$code.' '.($second['message'] ?? 'unknown'));
    $studentToken = $second['data']['token'];
    $studentUser = $second['data']['user']['id'];
    $studentTeacher = DB::table('students as s')->join('classes as c', 'c.id', '=', 's.current_class_id')
        ->where('s.user_id', $studentUser)->value('c.teacher_id');
    $profileQueryCount = 0;
    $measureProfile = false;
    DB::listen(function () use (&$profileQueryCount, &$measureProfile) {
        if ($measureProfile) $profileQueryCount++;
    });
    $apiProfile = [];
    foreach ([
        ['guru/dashboard', $teacherToken], ['guru/materi', $teacherToken], ['guru/soal', $teacherToken], ['guru/tugas', $teacherToken],
        ['siswa/beranda', $studentToken], ['siswa/materi', $studentToken], ['siswa/adaptif', $studentToken], ['siswa/tugas', $studentToken],
    ] as [$path, $token]) {
        $profileQueryCount = 0;
        $measureProfile = true;
        $startedAt = hrtime(true);
        [$profileStatus, $profileResponse] = $call('GET', $path, [], $token);
        $durationMs = round((hrtime(true) - $startedAt) / 1e6, 1);
        $measureProfile = false;
        $check($profileStatus === 200, 'Profile route failed: '.$path);
        if ($path === 'siswa/adaptif') {
            $adaptive = $profileResponse['data'] ?? [];
            $check(count($adaptive['aspects'] ?? []) === 4 && isset($adaptive['focus'], $adaptive['recommendation']['material_id']),
                'Adaptive result is incomplete after the consolidated evidence query.');
            $authorizedMaterialIds = DB::table('material_classes')->whereIn('class_id',
                DB::table('classes')->where('teacher_id', $studentTeacher ?? 0)->pluck('id'))->pluck('material_id')->all();
            $check(in_array($adaptive['recommendation']['material_id'] ?? null, $authorizedMaterialIds),
                'Adaptive recommendation points outside the student class scope.');
        }
        $apiProfile[] = $path.':'.$profileQueryCount.'/'.strlen(json_encode($profileResponse)).'B/'.$durationMs.'ms';
    }
    $check(DB::table('demo_sessions')->count() === 2, 'Demo sessions are not distinct.');
    $check(DB::table('materials')->count() === 37 && DB::table('questions')->count() === 188,
        'Synthetic content initialization did not clone 12 materials and 80 questions per session.');
    $check(DB::table('materials')->where('teacher_id',$teacher)->where('status','active')->count() === 12
        && DB::table('questions')->where('teacher_id',$teacher)->where('review_status','approved')->count() === 80,
        'Demo teacher did not receive the target material and question counts.');
    $typeCounts = DB::table('questions')->where('teacher_id',$teacher)->select('question_type',DB::raw('COUNT(*) as total'))->groupBy('question_type')->pluck('total','question_type');
    foreach (\App\Services\DemoQuestionCatalog::TARGETS as $type=>$expected) $check((int)($typeCounts[$type]??0)===$expected,'Demo question type count is wrong: '.$type);
    foreach (DB::table('questions')->where('teacher_id',$teacher)->get() as $fixtureQuestion) {
        $fixtureMaterial=DB::table('materials')->where('id',$fixtureQuestion->material_id)->where('teacher_id',$teacher)->first();
        $check($fixtureMaterial && $fixtureMaterial->aspect_code===$fixtureQuestion->aspect_code && (int)$fixtureMaterial->level===(int)$fixtureQuestion->level,
            'A demo question is linked to a mismatched or unauthorized material.');
        $rules=json_decode($fixtureQuestion->assessment??'{}',true)?:[];
        if (in_array($fixtureQuestion->question_type,['multiple_choice','audio_comprehension','true_false'],true)) {
            $opts=DB::table('question_options')->where('question_id',$fixtureQuestion->id)->get();
            $check($opts->count()>=2 && $opts->where('is_correct',true)->count()===1,'A choice question has invalid answer options.');
        }
        if ($fixtureQuestion->question_type==='oral_reading') $check(trim((string)$fixtureQuestion->target_text)!=='','An oral-reading example has no actual target text.');
        if ($fixtureQuestion->question_type==='essay') $check(!empty($rules['rubrik'])&&!empty($rules['contoh_jawaban']),'An essay example lacks its assessment rubric.');
        if (in_array($fixtureQuestion->question_type,['short_answer','word_arrangement'],true)) $check(!empty($rules['jawaban']),'A text-answer question lacks an answer rubric.');
        if ($fixtureQuestion->question_type==='word_arrangement') $check(empty($fixtureQuestion->stimulus_text),'Word arrangement exposes its correct word order in the stimulus.');
        if ($fixtureQuestion->question_type==='matching') $check(count($rules['pasangan']??[])>=2 && count(array_unique(array_column($rules['pasangan'],'kanan')))===count($rules['pasangan']),'A matching question has ambiguous pairs.');
        if ($fixtureQuestion->question_type==='audio_comprehension') {
            $attachment=DB::table('learning_attachments')->where('id',$rules['audio_id']??null)->where('teacher_id',$teacher)->where('mime','like','audio/%')->first();
            $check($attachment!==null && \Illuminate\Support\Facades\Storage::disk('local')->exists($attachment->path),'An audio question has no authorized playable asset.');
        }
    }
    foreach (DB::table('materials')->where('teacher_id',$teacher)->where('status','active')->get() as $demoMaterialRow) {
        $blocks=json_decode($demoMaterialRow->content_blocks??'[]',true)?:[];
        $check(DB::table('material_classes')->where('material_id',$demoMaterialRow->id)->count()===3,'A curriculum material is not available in each demo grade.');
    }
    [$code, $studentLearning] = $call('GET', 'auth/learning-data', [], $studentToken);
    $types = array_unique(array_column($studentLearning['data']['questions'] ?? [], 'question_type'));
    $check($code === 200 && count($studentLearning['data']['materials'] ?? []) === 12
        && count($types) === 8, 'Student learning data does not expose all eight isolated question types.');
    $check(! in_array($sentinelMaterial, array_column($studentLearning['data']['materials'], 'id')),
        'Student learning data includes a real QA material.');
    [$materialListCode, $materialList] = $call('GET', 'siswa/materi', [], $studentToken);
    $check($materialListCode === 200 && count($materialList['data'] ?? []) === 12
        && ! array_key_exists('content_blocks', $materialList['data'][0] ?? []),
        'Student material list should return compact card data while detail keeps lesson blocks.');
    $fullMaterialRowsBytes = strlen(json_encode(DB::table('materials')->where('teacher_id', $studentTeacher)->get()));
    $compactMaterialRowsBytes = strlen(json_encode($materialList['data'] ?? []));
    $demoStudentId = DB::table('students')->where('user_id', $studentUser)->value('id');
    foreach(['siswa/beranda','siswa/materi','siswa/latihan','siswa/tugas','siswa/diagnostik/aktif','siswa/perkembangan','siswa/adaptif','siswa/latihan/riwayat','siswa/evaluasi'] as $studentPage) {
        [$pageCode] = $call('GET',$studentPage,[],$studentToken);
        $check($pageCode===200,'Representative student demo page failed: '.$studentPage.' HTTP '.$pageCode);
    }
    $reviewedAnswer = DB::table('practice_attempt_answers as a')
        ->join('practice_attempts as p', 'p.id', '=', 'a.practice_attempt_id')
        ->where('p.student_id', $demoStudentId)->where('a.question_type', 'essay')
        ->first(['a.score', 'a.teacher_feedback']);
    $reviewedRows = DB::table('practice_attempt_answers as a')->join('practice_attempts as p','p.id','=','a.practice_attempt_id')
        ->where('p.student_id',$demoStudentId)->where('a.question_type','essay')->get(['p.status','a.score','a.teacher_feedback']);
    $check($reviewedAnswer && (float) $reviewedAnswer->score === 84.0
        && trim($reviewedAnswer->teacher_feedback) !== '',
        'Synthetic teacher feedback is missing from the completed student example: '.json_encode($reviewedRows));
    [$code, $diagnosticHistory] = $call('GET', 'siswa/diagnostik/hasil', [], $studentToken);
    $check($code === 200 && count($diagnosticHistory['data'] ?? []) === 1
        && ($diagnosticHistory['data'][0]['status'] ?? '') === 'completed',
        'Student demo lacks a completed example diagnostic.');
    [$code] = $call('GET', 'siswa/tugas', [], $studentToken);
    $check($code === 200 && DB::table('practice_attempts')->where('student_id', $demoStudentId)
        ->whereNotNull('assignment_id')->where('status', 'completed')->where('score', 100)->exists(),
        'Student demo lacks a completed example assignment.');
    $check(DB::table('classes')->where('teacher_id', $teacher)->count() === 3
        && DB::table('students')->whereIn('current_class_id', DB::table('classes')->where('teacher_id', $teacher)->pluck('id'))->count() === 15,
        'Teacher workspace lacks representative classes or students.');
    $check(DB::table('assignments')->where('teacher_id',$teacher)->count()===9
        && DB::table('diagnostic_attempts')->whereIn('student_id',DB::table('students')->whereIn('current_class_id',DB::table('classes')->where('teacher_id',$teacher)->pluck('id'))->pluck('id'))->where('status','completed')->count()===15,
        'Demo assignments or completed grade-appropriate diagnostic examples are incomplete.');
    $assignmentStatuses=DB::table('assignments')->where('teacher_id',$teacher)->select('status',DB::raw('COUNT(*) as total'))->groupBy('status')->pluck('total','status');
    foreach(['active'=>3,'closed'=>2,'scheduled'=>1,'draft'=>2,'archived'=>1] as $status=>$expected) $check((int)($assignmentStatuses[$status]??0)===$expected,'Demo assignment status distribution is incomplete.');
    foreach([1,2,3] as $grade) $check(DB::table('classes')->where('teacher_id',$teacher)->where('grade',$grade)->count()===1
        && DB::table('students')->whereIn('current_class_id',DB::table('classes')->where('teacher_id',$teacher)->where('grade',$grade)->pluck('id'))->count()===5,
        'Demo roster does not contain five students in each grade.');
    foreach([1=>1,2=>2,3=>2] as $grade=>$level) $check(DB::table('diagnostic_tests as t')
        ->join('classes as c','c.id','=','t.class_id')->join('diagnostic_test_questions as tq','tq.diagnostic_test_id','=','t.id')
        ->join('questions as q','q.id','=','tq.question_id')->where('t.teacher_id',$teacher)->where('c.grade',$grade)
        ->where('t.status','active')->where('q.level',$level)->count()===4,
        'Active diagnostic examples do not match the intended class reading level.');
    $check(DB::table('practice_attempts')->whereIn('student_id',DB::table('students')->whereIn('current_class_id',DB::table('classes')->where('teacher_id',$teacher)->pluck('id'))->pluck('id'))->whereNull('assignment_id')->where('status','completed')->where('question_count',2)->count()===60,
        'Thirty-day demo learning history is incomplete.');
    $check(DB::table('material_completions')->whereIn('student_id',DB::table('students')->whereIn('current_class_id',DB::table('classes')->where('teacher_id',$teacher)->pluck('id'))->pluck('id'))->count()>=50,
        'Demo material progress is not sufficiently varied.');
    $history=DB::table('practice_attempts')->whereIn('student_id',DB::table('students')->whereIn('current_class_id',DB::table('classes')->where('teacher_id',$teacher)->pluck('id'))->pluck('id'))
        ->whereNull('assignment_id')->where('question_count',2)->get(['score','started_at']);
    $historyDays=\Illuminate\Support\Carbon::parse($history->min('started_at'))->diffInDays(\Illuminate\Support\Carbon::parse($history->max('started_at')));
    $check((float)$history->min('score')===0.0 && (float)$history->max('score')===100.0 && $historyDays>=27,
        'Demo chart history lacks genuine score range or 30-day chronology.');
    [$code, $classResponse] = $call('GET', 'guru/kelas', [], $teacherToken);
    $classId = DB::table('classes')->where('teacher_id', $teacher)->value('id');
    $teacherStudentId=DB::table('students')->where('current_class_id',$classId)->orderBy('id')->value('id');
    $otherClass = DB::table('classes')->where('teacher_id', $studentTeacher)->value('id');
    $check($code === 200 && $classId !== $otherClass, 'Teacher class access failed.');
    foreach(['guru/materi','guru/soal','guru/tugas','guru/diagnostik','guru/siswa','guru/pendampingan','guru/rekaman',
        'guru/siswa/'.$teacherStudentId.'/adaptif','guru/perkembangan/kelas/'.$classId,'guru/perkembangan/siswa/'.$teacherStudentId,'guru/ai/status'] as $teacherPage) {
        [$pageCode] = $call('GET',$teacherPage,[],$teacherToken);
        $check($pageCode===200,'Representative teacher demo page failed: '.$teacherPage.' HTTP '.$pageCode);
    }
    [$code, $dashboard] = $call('GET', 'guru/dashboard', [], $teacherToken);
    $check($code === 200 && isset($dashboard['data']), 'Teacher demo dashboard failed.');
    [$code] = $call('GET', 'guru/laporan/kelas/'.$classId, [], $teacherToken);
    $check($code === 200, 'Teacher demo class report failed.');
    [$code, $pendingEssays] = $call('GET', 'guru/penilaian-esai', [], $teacherToken);
    $essayAttemptId = $pendingEssays['data'][0]['id'] ?? null;
    $check($code === 200 && count($pendingEssays['data'] ?? []) === 1 && $essayAttemptId,
        'Teacher demo lacks a pending sample assessment.');
    [$code, $essayDetail] = $call('GET', 'guru/penilaian-esai/practice/'.$essayAttemptId, [], $teacherToken);
    $answerId = $essayDetail['data']['answers'][0]['id'] ?? null;
    $check($code === 200 && $answerId, 'Teacher cannot inspect the sample assessment.');
    [$code] = $call('PUT', 'guru/penilaian-esai/practice/'.$essayAttemptId, [
        'nilai' => [['jawaban_id' => $answerId, 'skor' => 80,
            'komentar' => 'Bacaan contoh sudah jelas. Terus berlatih menyebutkan benda di sekitar.']],
        'terbitkan' => true,
    ], $teacherToken);
    $check($code === 200 && DB::table('practice_attempts')->find($essayAttemptId)->status === 'completed'
        && (float) DB::table('practice_attempts')->find($essayAttemptId)->score === 80.0,
        'Teacher sample assessment did not use the existing grading workflow.');
    [$code] = $call('GET', 'guru/perkembangan/kelas/'.$otherClass, [], $teacherToken);
    $check($code === 404, 'Cross-session class access allowed.');
    [$code] = $call('GET', 'guru/perkembangan/kelas/'.$sentinelClass, [], $teacherToken);
    $check($code === 404, 'Demo teacher accessed a real QA class.');
    [$code] = $call('GET', 'guru/siswa/'.$sentinelProfile, [], $teacherToken);
    $check($code === 404, 'Demo teacher accessed a real QA student.');
    [$code] = $call('GET', 'guru/materi/'.$sentinelMaterial, [], $teacherToken);
    $check($code === 404, 'Demo teacher accessed a real QA material.');
    [$code] = $call('GET', 'guru/rekaman/'.$sentinelRecording.'/audio', [], $teacherToken);
    $check($code === 404, 'Demo teacher accessed a real private recording.');
    [$code] = $call('GET', 'guru/laporan/kelas/'.$sentinelClass, [], $teacherToken);
    $check($code === 404, 'Demo report accessed a real QA class.');
    [$code] = $call('GET', 'guru/dashboard', [], $studentToken);
    $check($code === 403, 'Demo student accessed teacher dashboard.');
    [$code] = $call('GET', 'guru/siswa/'.DB::table('students')->where('current_class_id', $otherClass)->value('id'), [], $teacherToken);
    $check($code === 404, 'Cross-session student access allowed.');
    $ownMaterial = DB::table('materials')->where('teacher_id', $teacher)->orderBy('id')->value('id');
    $foreignMaterial = DB::table('materials')->where('teacher_id', '!=', $teacher)->orderBy('id')->value('id');
    [$code] = $call('GET', 'guru/materi/'.$foreignMaterial, [], $teacherToken);
    $check($code === 404, 'Cross-session material access allowed.');
    [$code] = $call('GET', 'siswa/materi/'.$ownMaterial, [], $studentToken);
    $check($code === 404, 'Demo student accessed another workspace.');
    [$code] = $call('POST', 'guru/ai/materi', ['aspek' => 'huruf'], $teacherToken);
    $check($code === 403, 'Demo teacher can consume provider quota.');
    [$code, $blockedLogin] = $call('POST', 'auth/login', [
        'username' => DB::table('users')->find($teacher)->username,
        'password' => 'guess-does-not-matter', 'role' => 'guru', 'device_name' => 'Demo QA',
    ]);
    $check($code === 401 && str_contains($blockedLogin['message'] ?? '', 'tombol mode demo'), 'Demo account accepted ordinary password login.');
    [$code] = $call('POST', 'siswa/rekaman', [], $studentToken);
    $check($code === 403, 'Demo student can upload recording.');
    [$code, $samples] = $call('GET', 'guru/ai/permintaan', [], $teacherToken);
    $check($code === 200 && count($samples['data'] ?? []) === 4, 'Studio examples are missing.');
    $materialSampleId=collect($samples['data'])->firstWhere('kind','materi')['id']??null;
    [$materialSampleCode,$materialSample]=$call('GET','guru/ai/permintaan/'.$materialSampleId,[],$teacherToken);
    [$materialSaveCode,$materialSave]=$call('POST','guru/ai/permintaan/'.$materialSampleId.'/simpan',
        ['items'=>$materialSample['data']['items']??[]],$teacherToken);
    $draftMaterialId=$materialSave['data']['ids'][0]??null;
    $check($materialSampleCode===200 && $materialSaveCode===200 && $draftMaterialId
        && DB::table('materials')->where('id',$draftMaterialId)->where('teacher_id',$teacher)->where('status','draft')->exists(),
        'Studio material example did not save as an isolated draft.');
    [$code, $sample] = $call('GET', 'guru/ai/permintaan/'.$samples['data'][0]['id'], [], $teacherToken);
    $check($code === 200 && ($sample['data']['usage']['total_tokens'] ?? null) === 0, 'Fixture token usage is incorrect.');
    [$code, $saved] = $call('POST', 'guru/ai/permintaan/'.$sample['data']['id'].'/simpan',
        ['items' => $sample['data']['items']], $teacherToken);
    $savedId = $saved['data']['ids'][0] ?? null;
    $check($code === 200 && $savedId && DB::table('questions')->where('id', $savedId)->where('teacher_id', $teacher)
        ->where('review_status', 'draft')->exists(), 'Studio sample did not save only as an isolated draft: HTTP '.$code.' '.json_encode($saved).' payload='.json_encode($sample['data']??null));
    [$code, $updatedQuestion] = $call('PUT', 'guru/soal/'.$savedId, [
        'aspek' => 'huruf', 'tingkat_kesulitan' => 1, 'tipe' => 'pilihan_ganda',
        'penggunaan' => 'latihan', 'pertanyaan' => 'Huruf awal kata api adalah ...',
        'opsi_jawaban' => ['A', 'B', 'D'], 'kunci_jawaban' => 'A', 'materi_id' => $ownMaterial,
    ], $teacherToken);
    $check($code === 200 && ($updatedQuestion['data']['id'] ?? null) === $savedId
        && DB::table('questions')->find($savedId)->prompt === 'Huruf awal kata api adalah ...',
        'Teacher cannot edit an isolated demo draft question.');
    [$code] = $call('PUT', 'guru/soal/'.$sentinelQuestion, [
        'aspek' => 'huruf', 'tingkat_kesulitan' => 1, 'tipe' => 'pilihan_ganda',
        'penggunaan' => 'latihan', 'pertanyaan' => 'Jangan ubah soal asli',
        'opsi_jawaban' => ['A', 'B'], 'kunci_jawaban' => 'A',
    ], $teacherToken);
    $check($code === 404 && DB::table('questions')->find($sentinelQuestion)->prompt === 'Baca A.',
        'Demo teacher changed a real QA question.');
    $check(DB::table('learning_audio')->count() === 0 && DB::table('ai_usage_logs')->count() === 0,
        'Demo created narration or provider usage.');
    [$code, $edited] = $call('PUT', 'guru/materi/'.$ownMaterial, [
        'judul' => 'Huruf A untuk dibaca', 'aspek' => 'huruf', 'tingkat_kesulitan' => 1,
        'status' => 'draft', 'konten' => 'Baca huruf A.', 'kelas' => [$classId],
    ], $teacherToken);
    $check($code === 200 && DB::table('materials')->find($ownMaterial)->title === 'Huruf A untuk dibaca',
        'Isolated material edit failed.');
    [$code] = $call('GET', 'auth/me', [], $teacherToken);
    $check($code === 200, 'Demo token cannot access authenticated profile.');
    $studentMaterial = DB::table('materials')->where('teacher_id', $studentTeacher)->where('status', 'active')->orderBy('id')->value('id');
    [$materialCode,$materialPage] = $call('GET','siswa/materi/'.DB::table('materials')->where('teacher_id',$studentTeacher)->where('title','Kurikulum sumber 12')->value('id'),[],$studentToken);
    $demoBlocks=$materialPage['data']['content_blocks']??[];
    if (is_string($demoBlocks)) $demoBlocks=json_decode($demoBlocks,true)??[];
    $check($materialCode===200 && collect($demoBlocks)->contains('jenis','video') && collect($demoBlocks)->contains('jenis','animation'),
        'Demo material lost its original video or animation content block: '.json_encode(['http'=>$materialCode,'body'=>$materialPage]));
    [$code] = $call('POST', 'siswa/materi/'.$studentMaterial.'/selesai', [], $studentToken);
    $check($code === 200, 'Demo student material completion failed.');
    [$code, $practice] = $call('POST', 'siswa/latihan/mulai', ['materi_id' => $studentMaterial], $studentToken);
    $check($code === 201 && isset($practice['data']), 'Demo practice start failed.');
    $attemptId = $practice['data']['hasil_id'];
    $audioQuestion = collect($practice['data']['soal'])->firstWhere('tipe','audio_comprehension');
    $audioId = $audioQuestion['penilaian']['audio_id'] ?? null;
    $check(is_string($audioId) && preg_match('/^[0-9a-f-]{36}$/i',$audioId), 'Demo audio question lacks a private attachment reference.');
    [$audioCode] = $call('GET','lampiran/'.$audioId,[],$studentToken);
    $check($audioCode===200,'Authorized demo student cannot play its approved sample audio.');
    [$foreignAudioCode] = $call('GET','lampiran/'.$audioId,[],$teacherToken);
    $check($foreignAudioCode===404,'Other demo workspace accessed a private audio attachment.');
    [$ttsCode] = $call('GET','learning-audio/question/'.$audioQuestion['soal_id'].'/instruction',[],$studentToken);
    $check($ttsCode===403,'Demo session unexpectedly enabled TTS/audio generation.');
    foreach ($practice['data']['soal'] as $question) {
        $sourceQuestion = DB::table('questions')->find($question['soal_id']);
        $rules = json_decode($sourceQuestion->assessment ?? '{}', true) ?: [];
        if (in_array($question['tipe'], ['multiple_choice','audio_comprehension','true_false'], true)) {
            $answer = DB::table('question_options')->where('question_id',$sourceQuestion->id)->where('is_correct',true)->value('option_text');
        } elseif (in_array($question['tipe'], ['short_answer','word_arrangement'], true)) {
            $answer = $question['tipe'] === 'word_arrangement'
                ? json_encode(preg_split('/\s+/u',trim($rules['jawaban'][0]??'')),JSON_UNESCAPED_UNICODE)
                : ($rules['jawaban'][0]??'');
        } elseif ($question['tipe'] === 'matching') {
            $answer = json_encode(array_column($rules['pasangan']??[],'kanan','kiri'),JSON_UNESCAPED_UNICODE);
        } else {
            $answer = $rules['contoh_jawaban'] ?? $sourceQuestion->target_text ?? '';
        }
        [$code] = $call('POST', "siswa/latihan/$attemptId/jawaban", [
            'soal_id' => $question['soal_id'], 'jawaban' => $answer,
        ], $studentToken);
        $check($code === 200, 'Demo student answer failed.');
    }
    [$code, $result] = $call('POST', "siswa/latihan/$attemptId/selesai", [], $studentToken);
    $check($code === 200 && ($result['data']['skor'] ?? null) == 100, 'Actual grading failed in demo: '.json_encode($result));
    [$code] = $call('POST', "siswa/latihan/$attemptId/selesai", [], $studentToken);
    $check($code === 200 && DB::table('practice_attempts')->where('id', $attemptId)->count() === 1, 'Duplicate finish created another attempt.');
    $check(DB::table('mastery_history')->where('practice_attempt_id', $attemptId)->count() === 1, 'Demo progress did not update exactly once.');
    $activeTest = DB::table('diagnostic_tests')->where('class_id',
        DB::table('students')->where('user_id', $studentUser)->value('current_class_id'))->value('id');
    [$code, $diagnostic] = $call('POST', 'siswa/diagnostik/mulai', ['tes_id' => $activeTest], $studentToken);
    $check($code === 201 && count($diagnostic['data']['soal'] ?? []) === 4, 'Demo diagnostic did not start.');
    $diagnosticId = $diagnostic['data']['hasil_id'];
    foreach ($diagnostic['data']['soal'] as $question) {
        $answer = DB::table('question_options')->where('question_id', $question['soal_id'])->where('is_correct', 1)->value('option_text');
        [$code] = $call('POST', "siswa/diagnostik/hasil/$diagnosticId/jawaban", [
            'soal_id' => $question['soal_id'], 'jawaban' => $answer,
        ], $studentToken);
        $check($code === 200, 'Demo diagnostic answer failed.');
    }
    [$code, $diagnosticResult] = $call('POST', "siswa/diagnostik/hasil/$diagnosticId/selesai", [], $studentToken);
    $check($code === 200 && DB::table('diagnostic_attempts')->find($diagnosticId)->overall_score == 100,
        'Demo diagnostic grading failed.');
    [$code] = $call('POST', 'auth/demo/start', ['role' => 'guru']);
    $check($code === 429 && DB::table('demo_sessions')->count() === 2, 'Session creation rate limit failed.');
    $session = app(DemoWorkspace::class)->sessionFor($studentUser);
    DB::table('demo_sessions')->where('id', $session->id)->update(['expires_at' => now()->subMinute()]);
    [$code] = $call('GET', 'auth/me', [], $studentToken);
    $check($code === 401, 'Expired demo token returned HTTP '.$code.': '.json_encode($session));
    $removed = app(DemoWorkspace::class)->cleanup(20);
    $check($removed === 1 && !app(DemoWorkspace::class)->sessionFor($studentUser), 'Expired session cleanup failed.');
    $check(app(DemoWorkspace::class)->cleanup(20) === 0, 'Cleanup is not idempotent.');
    [$code, $reset] = $call('POST', 'auth/demo/reset', [], $teacherToken);
    $check($code === 200 && isset($reset['data']['token']) && DB::table('demo_sessions')->count() === 1, 'Demo reset failed.');
    [$code] = $call('GET', 'auth/me', [], $teacherToken);
    $check($code === 401, 'Reset did not revoke old token.');
    [$code] = $call('POST', 'auth/logout', [], $reset['data']['token']);
    $check($code === 200 && DB::table('demo_sessions')->count() === 0, 'Demo logout cleanup failed.');
    $check(DB::table('users')->count() === 3 && DB::table('materials')->count() === 13
        && DB::table('questions')->count() === 28
        && DB::table('materials')->find($sentinelMaterial)->teacher_id === $sentinelTeacher,
        'Cleanup changed sentinel data or left synthetic records.');
    if (getenv('BACATEPAT_QA_CONCURRENCY') === '1') {
        if (! function_exists('proc_open')) throw new RuntimeException('proc_open is unavailable; concurrency test cannot run.');
        $worker = __DIR__.'/demo_concurrency_worker.php';
        $pidFile = getenv('BACATEPAT_CONCURRENCY_PIDFILE');
        if ($pidFile) file_put_contents($pidFile, getmypid().PHP_EOL, FILE_APPEND | LOCK_EX);
        foreach ([1, 5, 10] as $concurrentUsers) {
            $processes = [];
            $wallStarted = hrtime(true);
            for ($i = 0; $i < $concurrentUsers; $i++) {
                $pipes = [];
                $process = proc_open([PHP_BINARY, $worker, $qa], [0 => ['pipe', 'r'], 1 => ['pipe', 'w'], 2 => ['pipe', 'w']], $pipes);
                if (! is_resource($process)) throw new RuntimeException('Could not start isolated concurrency worker.');
                fclose($pipes[0]);
                $status = proc_get_status($process);
                if ($pidFile && ! empty($status['pid'])) file_put_contents($pidFile, $status['pid'].PHP_EOL, FILE_APPEND | LOCK_EX);
                $processes[] = ['process' => $process, 'stdout' => $pipes[1], 'stderr' => $pipes[2],
                    'pid' => $status['pid'], 'running' => $status['running'], 'initial_exit' => $status['exitcode']];
            }
            $results = [];
            foreach ($processes as $entry) {
                $stdout = stream_get_contents($entry['stdout']); fclose($entry['stdout']);
                $stderr = stream_get_contents($entry['stderr']); fclose($entry['stderr']);
                $closeExit = proc_close($entry['process']);
                $exit = $entry['running'] ? $closeExit : $entry['initial_exit'];
                $result = json_decode(trim($stdout), true);
                if ($exit !== 0 || ! ($result['ok'] ?? false)) throw new RuntimeException('Isolated concurrent demo start failed: '.trim($stderr ?: $stdout));
                $results[] = $result;
            }
            $sessions = DB::table('demo_sessions')->get(['teacher_user_id', 'student_user_id']);
            $teacherIds = $sessions->pluck('teacher_user_id')->map(fn ($id) => (int) $id)->all();
            $check(count($sessions) === $concurrentUsers && count(array_unique($teacherIds)) === $concurrentUsers,
                "Concurrent demo session isolation failed at $concurrentUsers users.");
            foreach ($teacherIds as $id) $check(DB::table('materials')->where('teacher_id', $id)->where('status', 'active')->count() === 12
                && DB::table('questions')->where('teacher_id', $id)->where('review_status', 'approved')->count() === 80,
                "Concurrent demo fixture count failed for user $id.");
            $latencies = array_column($results, 'elapsed_ms'); sort($latencies);
            $queryCounts = array_column($results, 'queries'); sort($queryCounts);
            $queries = array_sum($queryCounts);
            $heapBytes = array_column($results, 'peak_heap_bytes');
            $p95 = $latencies[max(0, (int) ceil(count($latencies) * .95) - 1)];
            $elapsed = round((hrtime(true) - $wallStarted) / 1e6, 1);
            echo "concurrency=$concurrentUsers; wall_ms=$elapsed; latency_ms=min:{$latencies[0]},median:{$latencies[(int) floor((count($latencies)-1)/2)]},p95:$p95,max:".end($latencies)
                .'; failures=0; queries='.$queries.'; query_count_min:'.$queryCounts[0].',median:'.$queryCounts[(int) floor((count($queryCounts)-1)/2)].',max:'.end($queryCounts)
                .'; php_peak_heap_max='.max($heapBytes).'; php_peak_heap_sum='.array_sum($heapBytes)."\n";
            foreach (DB::table('demo_sessions')->get() as $session) app(DemoWorkspace::class)->purge($session);
            $check(DB::table('demo_sessions')->count() === 0, "Concurrent demo cleanup failed at $concurrentUsers users.");
        }
    }
    arsort($demoQueryTables);
    $queryHotspots = implode(',', array_map(fn ($table, $count) => "$table:$count", array_slice(array_keys($demoQueryTables), 0, 6), array_slice(array_values($demoQueryTables), 0, 6)));
    echo "Demo isolated QA: $checks PASS; init_ms=$demoInitMs; init_queries=$demoInitQueries; role_init=teacher:{$demoPhaseMs['teacher']}ms/{$demoPhaseQueries['teacher']}q,student:{$demoPhaseMs['student']}ms/{$demoPhaseQueries['student']}q; query_hotspots=$queryHotspots; api_profile=".implode('|',$apiProfile)."; material_list_bytes=$compactMaterialRowsBytes; full_material_rows_bytes=$fullMaterialRowsBytes; materials=12/session; questions=80/session; classes=3/session; students=15/session; assignments=9/session; diagnostics=15/session; practice_attempts=60/session; provider requests 0; recordings 0.\n";
} catch (Throwable $failure) {
    fwrite(STDERR, 'Demo isolated QA failed: '.$failure->getMessage().PHP_EOL);
    $exitCode = 1;
} finally {
    DB::disconnect('mysql');
    config(['database.connections.mysql.database' => env('DB_DATABASE')]);
    DB::purge('mysql');
    DB::statement("DROP DATABASE `$qa`");
}
if (! empty($exitCode)) exit($exitCode);
