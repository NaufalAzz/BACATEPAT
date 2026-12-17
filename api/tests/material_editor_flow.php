<?php

use App\Models\User;
use Illuminate\Contracts\Http\Kernel;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Auth;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Http;

require __DIR__.'/../vendor/autoload.php';
$app=require __DIR__.'/../bootstrap/app.php';
$kernel=$app->make(Kernel::class);$kernel->bootstrap();
$qa='bacatepat_qa_material_editor_20261213';
config(['database.connections.mysql.database'=>$qa,'cache.default'=>'array','learning_audio.enabled'=>false,'services.learning_ai.key'=>null]);
DB::purge('mysql');
if (DB::connection()->getDatabaseName()!==$qa) throw new RuntimeException('Isolated QA database required.');
Http::preventStrayRequests();
$checks=0;
DB::beginTransaction();
try {
    $teacher=DB::table('users')->insertGetId(['name'=>'Guru QA Satu','username'=>'qa.editor.teacher','password_hash'=>bcrypt('qa-only'),'role'=>'guru']);
    $other=DB::table('users')->insertGetId(['name'=>'Guru QA Dua','username'=>'qa.editor.other','password_hash'=>bcrypt('qa-only'),'role'=>'guru']);
    $pupil=DB::table('users')->insertGetId(['name'=>'Siswa QA','username'=>'qa.editor.student','password_hash'=>bcrypt('qa-only'),'role'=>'siswa']);
    $class=DB::table('classes')->insertGetId(['teacher_id'=>$teacher,'name'=>'QA Kelas 1','grade'=>1,'school_year'=>'2026/2027']);
    $foreign=DB::table('classes')->insertGetId(['teacher_id'=>$other,'name'=>'QA Kelas 2','grade'=>1,'school_year'=>'2026/2027']);
    $student=DB::table('students')->insertGetId(['user_id'=>$pupil,'current_class_id'=>$class,'guardian_name'=>'Wali QA']);
    $tokens=[];
    foreach ([$teacher,$other,$pupil] as $id) $tokens[$id]=User::findOrFail($id)->createToken('material-editor-qa')->plainTextToken;
    $call=function (string $method,string $path,array $body,int $expected,int $user) use ($kernel,$tokens,&$checks) {
        Auth::forgetGuards();
        $request=Request::create('/api/v1/'.$path,$method,$body,[],[],['HTTP_ACCEPT'=>'application/json','HTTP_AUTHORIZATION'=>'Bearer '.$tokens[$user]]);
        $response=$kernel->handle($request);
        if ($response->getStatusCode()!==$expected) throw new RuntimeException("$method $path: expected $expected, received {$response->getStatusCode()} {$response->getContent()}");
        $checks++;
        return json_decode($response->getContent(),true);
    };
    $block=['id'=>'qa-text-1','jenis'=>'text','teks'=>'Buku itu baru.','keterangan'=>'Pahami Dulu'];
    $caption='Baca kata QA.';$reviewHash=\App\Services\LearningNarration::supertonicHash($caption);
    $animation=['id'=>'qa-animation-1','jenis'=>'animation','animation_type'=>'kata','steps'=>[['parts'=>['bo','la'],'focus'=>0,'caption'=>$caption,'audio_ref'=>['provider'=>'supertonic-3','hash'=>$reviewHash]]]];
    $first=['id'=>'qa-video-1','jenis'=>'youtube','url'=>'https://youtu.be/abcdefghijk','keterangan'=>'Mengenal kata','deskripsi'=>'Perhatikan bunyi awal kata.'];
    $second=['id'=>'qa-video-2','jenis'=>'youtube','url'=>'https://www.youtube.com/shorts/lmnopqrstuv','keterangan'=>'Contoh kedua'];
    $payload=['judul'=>'Materi QA editor','aspek'=>'kata','tingkat_kesulitan'=>1,'deskripsi'=>'Deskripsi QA','tujuan'=>'Mengenal kata','durasi_menit'=>7,'status'=>'draft','kelas'=>[$class],'blok'=>[$block,$first,$second]];
    $call('POST','guru/materi',array_replace($payload,['blok'=>[$animation]]),422,$teacher);
    $id=$call('POST','guru/materi',$payload,201,$teacher)['data']['id'];
    $detail=$call('GET',"guru/materi/$id",[],200,$teacher)['data'];
    if ($detail['status']!=='draft'||$detail['kelas']!==[$class]||strlen($detail['revision'])!==64) throw new RuntimeException('Material detail or class mapping mismatch');$checks++;
    $stored=json_decode($detail['content_blocks'],true);
    if (count($stored)!==3||$stored[1]['id']!=='qa-video-1'||$stored[2]['id']!=='qa-video-2'||$stored[1]['deskripsi']!=='Perhatikan bunyi awal kata.') throw new RuntimeException('Multiple video blocks were not preserved');$checks++;
    $edited=$payload;$edited['revision']=$detail['revision'];$edited['judul']='Materi QA diperbarui';$edited['blok']=[$second,$block,$first];
    $call('PUT',"guru/materi/$id",$edited,200,$teacher);
    $updated=$call('GET',"guru/materi/$id",[],200,$teacher)['data'];
    $ordered=json_decode($updated['content_blocks'],true);
    if ($ordered[0]['id']!=='qa-video-2'||$updated['status']!=='draft'||$updated['title']!=='Materi QA diperbarui') throw new RuntimeException('Edit, reorder, or status preservation failed');$checks++;
    $call('PUT',"guru/materi/$id",$edited,409,$teacher);
    $call('PUT',"guru/materi/$id",array_replace($edited,['revision'=>$updated['revision'],'kelas'=>[$foreign]]),422,$teacher);
    $call('PUT',"guru/materi/$id",array_replace($edited,['revision'=>$updated['revision'],'kelas'=>[$foreign]]),404,$other);
    $call('POST','guru/materi',$payload,403,$pupil);
    $call('GET',"siswa/materi/$id",[],404,$pupil);
    DB::table('materials')->where('id',$id)->update(['content_blocks'=>json_encode([$animation],JSON_UNESCAPED_UNICODE)]);
    $current=$call('GET',"guru/materi/$id",[],200,$teacher)['data'];
    $preserved=$payload;$preserved['revision']=$current['revision'];$preserved['blok']=[$animation];
    $call('PUT',"guru/materi/$id",$preserved,200,$teacher);
    $savedBlocks=json_decode(DB::table('materials')->where('id',$id)->value('content_blocks'),true);
    if (($savedBlocks[0]['steps'][0]['audio_ref']['hash']??null)!==$reviewHash) throw new RuntimeException('Reviewed audio reference was not preserved by edit');$checks++;
    $changed=$preserved;$changed['revision']=$call('GET',"guru/materi/$id",[],200,$teacher)['data']['revision'];$changed['blok'][0]['steps'][0]['caption']='Caption berubah.';
    $call('PUT',"guru/materi/$id",$changed,422,$teacher);
    echo "PASS $checks; FAIL 0; QA transaction rolled back\n";
} finally {DB::rollBack();Auth::forgetGuards();}
