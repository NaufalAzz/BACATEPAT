<?php

use App\Models\User;
use App\Services\AttemptQuestions;
use App\Services\QuestionAssessment;
use Illuminate\Contracts\Http\Kernel;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Auth;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Http;

putenv('CACHE_STORE=array');
require __DIR__.'/../vendor/autoload.php';
$app=require __DIR__.'/../bootstrap/app.php';$kernel=$app->make(Kernel::class);$kernel->bootstrap();
set_exception_handler(function(Throwable $e){fwrite(STDERR,$e->getMessage().PHP_EOL);exit(1);});
if(getenv('BACATEPAT_INTEGRATION_TEST')!=='1'||!str_contains(DB::connection()->getDatabaseName(),'_qa_'))throw new RuntimeException('Isolated QA database required.');
config(['cache.default'=>'array','learning_audio.enabled'=>false,'learning_audio.supertonic_python'=>null,'services.learning_ai.key'=>null]);Http::preventStrayRequests();
$checks=0;DB::beginTransaction();
try{
    $teacher=User::where('username','demo.guru.rina')->firstOrFail();$token=$teacher->createToken('questions-qa')->plainTextToken;
    $student=DB::table('students')->where('user_id',User::where('username','demo.siswa.andi')->value('id'))->firstOrFail();
    $call=function($method,$path,$body=[],$status=200)use($kernel,$token,&$checks){Auth::forgetGuards();$r=Request::create('/api/v1/'.$path,$method,$body,[],[],['HTTP_ACCEPT'=>'application/json','HTTP_AUTHORIZATION'=>'Bearer '.$token]);$res=$kernel->handle($r);if($res->getStatusCode()!==$status)throw new RuntimeException("$method $path: ".(json_decode($res->getContent(),true)['message']??$res->getStatusCode()));$checks++;return json_decode($res->getContent(),true);};
    $assert=function($ok,$message)use(&$checks){if(!$ok)throw new RuntimeException($message);$checks++;};
    $asset='10000000-0000-4000-8000-000000000001';
    DB::table('learning_attachments')->insert(['id'=>$asset,'teacher_id'=>$teacher->id,'path'=>'qa-only','mime'=>'audio/mpeg','name'=>'QA','size'=>1]);
    $variants=[
        'pilihan_ganda'=>['opsi_jawaban'=>['A','B'],'kunci_jawaban'=>'A'],
        'baca_lisan'=>['teks_target'=>'Ibu membaca buku.'],
        'jawaban_singkat'=>['penilaian'=>['jawaban'=>['Buku','Kitab']]],
        'esai'=>['penilaian'=>['rubrik'=>'Kesesuaian isi: 60; kelengkapan: 40.','contoh_jawaban'=>'Ibu membaca buku.','skor_maksimal'=>10]],
        'pemahaman_audio'=>['opsi_jawaban'=>['Buku','Bola'],'kunci_jawaban'=>'Buku','penilaian'=>['audio_id'=>$asset]],
        'susun_kata'=>['penilaian'=>['jawaban'=>['Ibu membaca buku']]],
        'menjodohkan'=>['penilaian'=>['pasangan'=>[['kiri'=>'A','kanan'=>'Apel'],['kiri'=>'B','kanan'=>'Buku']]]],
        'benar_salah'=>['kunci_jawaban'=>'Benar'],
    ];$ids=[];
    foreach($variants as $type=>$extra){$data=$extra+['aspek'=>'kata','tingkat_kesulitan'=>1,'tipe'=>$type,'penggunaan'=>'keduanya','pertanyaan'=>'Pertanyaan QA '.$type];$id=$call('POST','guru/soal',$data,201)['data']['id'];$ids[]=$id;$call('PATCH','guru/soal/'.$id.'/review',['status_review'=>'disetujui']);$q=$call('GET','guru/soal/'.$id)['data'];$assert($q['question_type']===QuestionAssessment::TYPES[$type],'Type lost');}
    $teacherData=$call('GET','auth/learning-data')['data'];
    $essay=collect($teacherData['questions'])->firstWhere('id',$ids[3]);
    $assert(!empty(json_decode($essay['assessment'],true)['rubrik']),'Teacher rubric missing from shared data');
    $studentUser=User::findOrFail($student->user_id);$studentToken=$studentUser->createToken('questions-student-qa')->plainTextToken;
    Auth::forgetGuards();
    $studentResponse=$kernel->handle(Request::create('/api/v1/auth/learning-data','GET',[],[],[],['HTTP_ACCEPT'=>'application/json','HTTP_AUTHORIZATION'=>'Bearer '.$studentToken]));
    $assert($studentResponse->getStatusCode()===200,'Student learning data unavailable');
    foreach(json_decode($studentResponse->getContent(),true)['data']['questions'] as $row) $assert(!array_key_exists('assessment',$row),'Private assessment leaked to student');
    $call('POST','guru/soal',['aspek'=>'kata','tingkat_kesulitan'=>1,'tipe'=>'esai','penggunaan'=>'latihan','pertanyaan'=>'QA','penilaian'=>['rubrik'=>'']],422);
    $attempt=DB::table('practice_attempts')->insertGetId(['student_id'=>$student->id,'class_id'=>$student->current_class_id,'material_title_snapshot'=>'QA typed snapshots','aspect_code'=>'kata','level_snapshot'=>1,'attempt_number'=>1,'started_at'=>now(),'question_count'=>8,'correct_count'=>0]);
    AttemptQuestions::Practice->snapshot($attempt,DB::table('questions')->whereIn('id',$ids)->orderBy('id')->get());
    $shown=AttemptQuestions::Practice->present($attempt,true);
    foreach($shown['soal'] as $q){$assert(array_intersect_key($q->penilaian,array_flip(['rubrik','contoh_jawaban','jawaban','pasangan']))===[],'Answer key leaked');}
    $answers=['A',null,'  BUKU  ','Jawaban siswa','Buku',json_encode(['Ibu','membaca','buku']),json_encode(['A'=>'Apel','B'=>'Buku']),'Benar'];
    foreach($ids as $i=>$id){if($i===1)continue;AttemptQuestions::Practice->saveChoice($attempt,$id,$answers[$i]);$score=DB::table('practice_attempt_answers')->where('practice_attempt_id',$attempt)->where('question_id',$id)->value('score');$assert($i===3?$score===null:(float)$score===100.0,'Wrong auto/manual score');}
    foreach([[5,'["Ibu"]'],[5,'[["Ibu"],"membaca","buku"]'],[6,'{"A":"Apel"}'],[6,'{"A":"Apel","B":"Apel"}']] as [$index,$invalid]) {
        try { AttemptQuestions::Practice->saveChoice($attempt,$ids[$index],$invalid); throw new RuntimeException('Malformed answer accepted'); }
        catch(\Symfony\Component\HttpKernel\Exception\HttpException $e) { $assert($e->getStatusCode()===422,'Wrong invalid-answer status'); }
    }
    AttemptQuestions::Practice->saveChoice($attempt,$ids[5],'["Ibu"]',true);
    $draft=DB::table('practice_attempt_answers')->where('practice_attempt_id',$attempt)->where('question_id',$ids[5])->first();
    $assert($draft->answered_at===null&&$draft->score===null&&$draft->response_text==='["Ibu"]','Partial draft treated as submitted');
    AttemptQuestions::Practice->saveChoice($attempt,$ids[5],$answers[5]);
    $restored=AttemptQuestions::Practice->present($attempt,true);
    $assert($restored['soal'][5]->jawaban===$answers[5],'Structured response did not round-trip');
    $assert($restored['soal'][5]->versi===3,'Response revision not incremented');
    $copy=$call('PUT','guru/soal/'.$ids[0],['aspek'=>'kata','tingkat_kesulitan'=>1,'tipe'=>'pilihan_ganda','penggunaan'=>'latihan','pertanyaan'=>'Revised','opsi_jawaban'=>['A','B'],'kunci_jawaban'=>'B'])['data']['id'];
    $assert($copy!==$ids[0],'Referenced question overwritten');
    $assert(DB::table('practice_attempt_answers')->where('practice_attempt_id',$attempt)->where('question_id',$ids[0])->value('correct_answer_snapshot')==='A','Snapshot changed');
    $assert(QuestionAssessment::score('matching',['pasangan'=>[['kiri'=>'A','kanan'=>'Apel'],['kiri'=>'B','kanan'=>'Buku']]],['A'=>'Apel','B'=>'Salah'])===50.0,'Matching partial score incorrect');
    $assert(QuestionAssessment::score('short_answer',['jawaban'=>['buku']],'bola')===0.0,'Wrong answer scored as correct');
    DB::table('practice_attempt_answers')->where('practice_attempt_id',$attempt)->where('question_type','oral_reading')->update(['score'=>80,'answered_at'=>now()]);
    DB::table('practice_attempts')->where('id',$attempt)->update(['status'=>'waiting_teacher','finished_at'=>now()]);
    $list=$call('GET','guru/penilaian-esai')['data'];$assert(collect($list)->contains('id',$attempt),'Pending essay missing from workspace');
    $detail=$call('GET',"guru/penilaian-esai/practice/$attempt")['data'];$essay=collect($detail['answers'])->firstWhere('question_type','essay');
    $grade=['nilai'=>[['jawaban_id'=>$essay['id'],'skor'=>70,'komentar'=>'Perjelas isi bacaan.']],'terbitkan'=>true];
    $call('PUT',"guru/penilaian-esai/practice/$attempt",$grade);
    $assert(DB::table('practice_attempts')->find($attempt)->status==='completed','Manual practice grading did not finalize');
    $call('PUT',"guru/penilaian-esai/practice/$attempt",$grade);
    $assert(DB::table('mastery_history')->where('practice_attempt_id',$attempt)->count()===1,'Manual grading counted twice');
    $extra=[];foreach(['huruf','suku_kata','kalimat'] as $aspect){$qid=$call('POST','guru/soal',['aspek'=>$aspect,'tingkat_kesulitan'=>1,'tipe'=>'jawaban_singkat','penggunaan'=>'diagnostik','pertanyaan'=>'QA '.$aspect,'penilaian'=>['jawaban'=>['Buku']]],201)['data']['id'];$call('PATCH',"guru/soal/$qid/review",['status_review'=>'disetujui']);$extra[]=['soal_id'=>$qid,'urutan'=>count($extra)+3];}
    $test=$call('POST','guru/diagnostik',['judul'=>'QA diagnostic essay','kelas_id'=>$student->current_class_id,'soal'=>[['soal_id'=>$ids[3],'urutan'=>1],['soal_id'=>$ids[2],'urutan'=>2],...$extra]],201)['data']['id'];
    $call('PATCH',"guru/diagnostik/$test/status",['status'=>'aktif']);
    $studentCall=function($path,$body=[],$expected=200)use($kernel,$studentToken,&$checks){Auth::forgetGuards();$r=$kernel->handle(Request::create('/api/v1/'.$path,'POST',$body,[],[],['HTTP_ACCEPT'=>'application/json','HTTP_AUTHORIZATION'=>'Bearer '.$studentToken]));if($r->getStatusCode()!==$expected)throw new RuntimeException($path.': '.$r->getContent());$checks++;return json_decode($r->getContent(),true);};
    $diagnostic=$studentCall('siswa/diagnostik/mulai',['tes_id'=>$test],201)['data']['hasil_id'];
    $studentCall("siswa/diagnostik/hasil/$diagnostic/jawaban",['soal_id'=>$ids[3],'jawaban'=>'Ibu membaca buku.']);
    $studentCall("siswa/diagnostik/hasil/$diagnostic/jawaban",['soal_id'=>$ids[2],'jawaban'=>'Buku']);
    foreach($extra as $q)$studentCall("siswa/diagnostik/hasil/$diagnostic/jawaban",['soal_id'=>$q['soal_id'],'jawaban'=>'Buku']);
    $studentCall("siswa/diagnostik/hasil/$diagnostic/selesai");
    $assert(DB::table('diagnostic_attempts')->find($diagnostic)->overall_score===null,'Diagnostic finalized before essay assessment');
    $detail=$call('GET',"guru/penilaian-esai/diagnostic/$diagnostic")['data'];$essay=collect($detail['answers'])->firstWhere('question_type','essay');
    $call('PUT',"guru/penilaian-esai/diagnostic/$diagnostic",['nilai'=>[['jawaban_id'=>$essay['id'],'skor'=>80,'komentar'=>'Sesuai bacaan.']],'terbitkan'=>true]);
    $assert((float)DB::table('diagnostic_attempts')->find($diagnostic)->overall_score===97.5,'Diagnostic essay final grade incorrect');
    echo "PASS $checks; FAIL 0\n";
}finally{DB::rollBack();Auth::forgetGuards();}
