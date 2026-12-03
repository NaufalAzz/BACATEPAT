<?php
use App\Models\User;
use Illuminate\Contracts\Http\Kernel;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Auth;
use Illuminate\Support\Facades\DB;
require __DIR__.'/../vendor/autoload.php';
$app=require __DIR__.'/../bootstrap/app.php';
$kernel=$app->make(Kernel::class);$kernel->bootstrap();
if(getenv('BACATEPAT_INTEGRATION_TEST')!=='1' || !str_contains(DB::connection()->getDatabaseName(),'_qa_')) throw new RuntimeException('Isolated QA database required.');
$checks=[];
DB::beginTransaction();
try {
    $teacher=User::where('username','demo.guru.rina')->firstOrFail();
    $token=$teacher->createToken('release-qa')->plainTextToken;
    $call=function($method,$path,$body=[],$status=200,$bearer=null) use($kernel,$token,&$checks) {
        Auth::forgetGuards();
        $request=Request::create('/api/v1/'.$path,$method,$body,[],[],['HTTP_ACCEPT'=>'application/json','HTTP_AUTHORIZATION'=>'Bearer '.($bearer??$token)]);
        $response=$kernel->handle($request);
        $actual=$response->getStatusCode();
        $checks[]=['method'=>$method,'path'=>$path,'expected'=>$status,'actual'=>$actual,'result'=>$actual===$status?'PASS':'FAIL'];
        if($actual!==$status) throw new RuntimeException("$method $path: $actual (expected $status): ".$response->getContent());
        return json_decode($response->getContent(),true);
    };
    $suffix=bin2hex(random_bytes(5));
    $class=$call('POST','guru/kelas',['nama_kelas'=>'Transaction '.$suffix,'tingkat'=>1,'tahun_ajaran'=>'2026/2027'],201)['data']['id'];
    $body=['nama'=>'Siswa transaksi QA','username'=>'qa.atomic.'.$suffix,'password'=>'QA-only-2026!','kelas_id'=>$class,'nama_wali'=>'Wali QA','persetujuan_wali'=>true,'persetujuan_ai'=>true];
    $id=$call('POST','guru/siswa',$body,201)['data']['siswa_id'];
    if(DB::table('students')->where('id',$id)->value('ai_consent')!=1) throw new RuntimeException('Consent was not persisted atomically.');
    $invalid=array_replace($body,['username'=>'qa.invalid.'.$suffix,'persetujuan_wali'=>false]);
    $call('POST','guru/siswa',$invalid,422);
    if(DB::table('users')->where('username',$invalid['username'])->exists()) throw new RuntimeException('Invalid consent left an orphan account.');
    $bad=array_replace($body,['nama'=>'MUST ROLL BACK','kelas_id'=>999999999]);
    $call('PUT','guru/siswa/'.$id,$bad,404);
    if(DB::table('users')->where('username',$body['username'])->value('name')!==$body['nama']) throw new RuntimeException('Failed edit partially committed.');
    $call('PATCH','guru/siswa/'.$id.'/pendampingan',['perlu_pendampingan'=>true]);
    $support=$call('GET','guru/pendampingan')['data'];
    if(!collect($support)->contains('siswa_id',$id)) throw new RuntimeException('Manual support missing from API list.');
    $call('PATCH','guru/siswa/'.$id.'/pendampingan',['perlu_pendampingan'=>false]);
    if(DB::table('students')->where('id',$id)->value('teacher_support_required')!=0) throw new RuntimeException('Support reversal not persisted.');
    $question=['aspek'=>'huruf','tingkat_kesulitan'=>1,'tipe'=>'pilihan_ganda','penggunaan'=>'diagnostik','pertanyaan'=>'Pilih A','opsi_jawaban'=>['A','B'],'kunci_jawaban'=>'A','petunjuk'=>'Cari A','umpan_balik'=>'Tepat.'];
    $q=$call('POST','guru/soal',$question,201)['data']['id'];
    $call('PATCH','guru/soal/'.$q.'/review',['status_review'=>'disetujui']);
    $call('POST','guru/diagnostik',['judul'=>'QA snapshot','kelas_id'=>$class,'soal'=>[['soal_id'=>$q,'urutan'=>1]]],201);
    $new=$call('PUT','guru/soal/'.$q,array_replace($question,['pertanyaan'=>'Pilih B','kunci_jawaban'=>'B']))['data']['id'];
    if($new===$q || DB::table('questions')->where('id',$q)->value('prompt')!=='Pilih A') throw new RuntimeException('Referenced question was overwritten.');
    if(DB::table('questions')->where('id',$new)->value('explanation')!=='Tepat.') throw new RuntimeException('Feedback lost after refresh.');
    $newStatus=$call('PATCH','guru/soal/'.$q.'/review',['status_review'=>'nonaktif'])['data']['id'];
    if($newStatus===$q || DB::table('questions')->where('id',$q)->value('review_status')!=='approved' || DB::table('question_options')->where('question_id',$newStatus)->count()!==2) throw new RuntimeException('Referenced review mutated the old version.');
    $student=User::where('username',$body['username'])->firstOrFail();$studentToken=$student->createToken('qa-student')->plainTextToken;
    $call('GET','guru/rekaman',[],403,$studentToken);
    $call('GET','siswa/diagnostik/hasil/999999999/soal',[],404,$studentToken);
    $record=DB::table('voice_recordings')->whereNotNull('private_storage_path')->orderByDesc('id')->first();
    if($record) {
        DB::table('students')->where('id',$record->student_id)->update(['parent_consent'=>false]);
        $call('GET','guru/rekaman/'.$record->id.'/audio',[],404);
    }
    $call('PUT','auth/password',['password_lama'=>'wrong','password_baru'=>'QA-new-password-2026!'],422);
    $call('PUT','auth/password',['password_lama'=>'BacaTepatDemo26!','password_baru'=>'QA-new-password-2026!']);
    if(!\Illuminate\Support\Facades\Hash::check('QA-new-password-2026!', User::find($teacher->id)->password_hash)) throw new RuntimeException('Password hash was not updated.');
    echo json_encode(['PASS'=>count($checks),'FAIL'=>0,'checks'=>$checks],JSON_PRETTY_PRINT)."\n";
} finally { DB::rollBack(); Auth::forgetGuards(); }
