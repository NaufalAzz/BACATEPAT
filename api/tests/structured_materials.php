<?php

use App\Models\User;
use Illuminate\Contracts\Http\Kernel;
use Illuminate\Http\Request;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Auth;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Storage;

require __DIR__.'/../vendor/autoload.php';
$app=require __DIR__.'/../bootstrap/app.php';
$kernel=$app->make(Kernel::class);$kernel->bootstrap();
if (getenv('BACATEPAT_INTEGRATION_TEST')!=='1'||!str_contains(DB::connection()->getDatabaseName(),'_qa_')) throw new RuntimeException('Isolated QA database required.');
config(['cache.default'=>'array','learning_audio.enabled'=>false,'learning_audio.supertonic_python'=>null,'services.learning_ai.key'=>null]);
Http::preventStrayRequests();
$disk=Storage::fake('local');$checks=0;
DB::beginTransaction();
try {
    $teacher=User::where('username','demo.guru.rina')->firstOrFail();
    $pupil=User::where('username','demo.siswa.andi')->firstOrFail();
    $student=DB::table('students')->where('user_id',$pupil->id)->firstOrFail();
    $token=$teacher->createToken('materials-qa')->plainTextToken;
    $studentToken=$pupil->createToken('materials-qa')->plainTextToken;
    $call=function($method,$path,$body=[],$expected=200,$bearer=null,$files=[])use($kernel,$token,&$checks){
        Auth::forgetGuards();
        $r=Request::create('/api/v1/'.$path,$method,$body,[],$files,['HTTP_ACCEPT'=>'application/json','HTTP_AUTHORIZATION'=>'Bearer '.($bearer??$token)]);
        $response=$kernel->handle($r);
        if($response->getStatusCode()!==$expected)throw new RuntimeException("$method $path: ".$response->getStatusCode().' '.$response->getContent());
        $checks++;return json_decode($response->getContent(),true);
    };
    $assert=function($ok,$message)use(&$checks){if(!$ok)throw new RuntimeException($message);$checks++;};
    $payload=['judul'=>'Bacaan mandiri QA','aspek'=>'kata','tingkat_kesulitan'=>1,'deskripsi'=>'Deskripsi','tujuan'=>'Membaca kata','durasi_menit'=>5,'blok'=>[['jenis'=>'text','teks'=>'Ibu membaca buku.']],'kelas'=>[$student->current_class_id]];
    $id=$call('POST','guru/materi',$payload,201)['data']['id'];
    $call('GET','siswa/materi/'.$id,[],404,$studentToken);
    $call('PATCH','guru/materi/'.$id.'/status',['status'=>'aktif']);
    $detail=$call('GET','siswa/materi/'.$id,[],200,$studentToken)['data'];
    $assert($detail['content']==='Ibu membaca buku.'&&!$detail['practice_available'],'Independent material must not need questions.');
    $call('POST','siswa/materi/'.$id.'/selesai',[],200,$studentToken);
    $call('POST','siswa/materi/'.$id.'/selesai',[],200,$studentToken);
    $assert(DB::table('material_completions')->where('material_id',$id)->count()===1,'Completion must be idempotent.');
    $class=$call('POST','guru/kelas',['nama_kelas'=>'Restricted QA','tingkat'=>1,'tahun_ajaran'=>'2026/2027'],201)['data']['id'];
    $call('PUT','guru/materi/'.$id,array_replace($payload,['kelas'=>[$class]]));
    $call('GET','siswa/materi/'.$id,[],404,$studentToken);
    $call('GET','learning-audio/material/'.$id.'/content',[],404,$studentToken);
    $call('POST','siswa/latihan/mulai',['materi_id'=>$id],404,$studentToken);
    $all=$call('GET','auth/learning-data',[],200,$studentToken)['data']['materials'];
    $assert(!collect($all)->contains('id',$id),'Learning-data leaked class-restricted material.');
    foreach (['http://example.com/v','javascript:alert(1)','https://127.0.0.1/a','https://localhost/a','https://user@example.com/a'] as $url) {
        $call('PUT','guru/materi/'.$id,array_replace($payload,['blok'=>[['jenis'=>'video','url'=>$url]]]),422);
    }
    $call('PUT','guru/materi/'.$id,array_replace($payload,['blok'=>[['jenis'=>'youtube','url'=>'https://youtu.be/abcdefghijk']]]));
    $blocks=json_decode(DB::table('materials')->where('id',$id)->value('content_blocks'),true);
    $assert($blocks[0]['url']==='https://www.youtube-nocookie.com/embed/abcdefghijk','YouTube normalization was not persisted.');
    $call('POST','guru/materi',$payload,403,$studentToken);
    $call('POST','guru/lampiran',[],422,null,['file'=>UploadedFile::fake()->create('unsafe.html',1,'text/html')]);
    $png=base64_decode('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+a3ioAAAAASUVORK5CYII=');
    $file=UploadedFile::fake()->createWithContent('gambar.png',$png);
    $asset=$call('POST','guru/lampiran',[],201,null,['file'=>$file])['data']['id'];
    $call('GET','lampiran/'.$asset,[],404,$studentToken);
    $call('PUT','guru/materi/'.$id,array_replace($payload,['sampul_id'=>$asset,'blok'=>[['jenis'=>'image','lampiran_id'=>$asset,'atribusi'=>'QA'],['jenis'=>'text','teks'=>'Bacaan QA']]]));
    $call('GET','lampiran/'.$asset,[],200,$studentToken);
    $call('PATCH','guru/materi/'.$id.'/status',['status'=>'arsip']);
    $call('GET','lampiran/'.$asset,[],404,$studentToken);
    $assert(DB::table('learning_audio')->where('status','queued')->count()===0,'Generation unexpectedly queued.');
    echo "PASS $checks; FAIL 0\n";
} finally {DB::rollBack();Auth::forgetGuards();}
