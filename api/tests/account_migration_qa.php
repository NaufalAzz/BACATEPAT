<?php

declare(strict_types=1);

use Bacatepat\AccountMigration\AccountMigrationImporter;
use Illuminate\Contracts\Console\Kernel;
use Illuminate\Support\Facades\Artisan;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;

$payloadFile=getenv('BCT_QA_PAYLOAD');
if(!$payloadFile||!is_file($payloadFile)){fwrite(STDERR,"BCT_QA_PAYLOAD must point to a temporary local export.\n");exit(2);}
$payload=json_decode(file_get_contents($payloadFile),true,512,JSON_THROW_ON_ERROR);
require __DIR__.'/../vendor/autoload.php';$app=require __DIR__.'/../bootstrap/app.php';$app->make(Kernel::class)->bootstrap();
require __DIR__.'/../tools/account-migration/AccountMigrationImporter.php';
$sourceDb=config('database.connections.mysql.database');$qa='bacatepat_qa_account_migration_'.bin2hex(random_bytes(5));DB::statement("CREATE DATABASE `$qa` CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci");$checks=0;$check=static function(bool $ok,string $label)use(&$checks){if(!$ok)throw new RuntimeException($label);$checks++;};
$mediaRoot=storage_path('app/private/account-migrations/'.$payload['package_id']);
try{
 config(['database.connections.mysql.database'=>$qa]);DB::purge('mysql');Artisan::call('migrate',['--force'=>true]);
 $sentinel=DB::table('users')->insertGetId(['name'=>'QA unrelated sentinel','username'=>'qa.unrelated.sentinel','role'=>'guru','password_hash'=>Hash::make('SentinelPass123')]);
 $importer=new AccountMigrationImporter();
 $wrongRole=DB::table('users')->insertGetId(['name'=>'QA role collision','username'=>'rina.marlina','role'=>'siswa','password_hash'=>Hash::make('CollisionPass123')]);
 try{$importer->run($payload,false);$roleConflict=false;}catch(RuntimeException $e){$roleConflict=str_contains($e->getMessage(),'role yang berbeda');}
 $check($roleConflict,'Wrong-role username collision was not rejected.');DB::table('users')->where('id',$wrongRole)->delete();
 $teacherId=DB::table('users')->insertGetId(['name'=>'Rina Marlina','username'=>'rina.marlina','role'=>'guru','password_hash'=>Hash::make('OldTeacherPass123')]);
 $classSource=$payload['tables']['classes'][0];unset($classSource['id']);$classSource['teacher_id']=$teacherId;$seedClass=DB::table('classes')->insertGetId($classSource);
 $materialSource=null;foreach($payload['tables']['materials'] as $candidate)if(empty($candidate['cover_attachment_id'])){$materialSource=$candidate;break;}
 if(!$materialSource)throw new RuntimeException('QA source has no attachment-free material for duplicate coverage.');$seedMaterial=$materialSource;unset($seedMaterial['id']);$seedMaterial['teacher_id']=$teacherId;$seedMaterialId=DB::table('materials')->insertGetId($seedMaterial);
 $questionSource=null;foreach($payload['tables']['questions'] as $candidate)if((string)($candidate['material_id']??'')===(string)$materialSource['id']){$questionSource=$candidate;break;}
 if(!$questionSource)throw new RuntimeException('QA source has no related question for duplicate coverage.');$seedQuestion=$questionSource;unset($seedQuestion['id']);$seedQuestion['teacher_id']=$teacherId;$seedQuestion['material_id']=$seedMaterialId;$seedQuestionId=DB::table('questions')->insertGetId($seedQuestion);
 foreach($payload['tables']['question_options'] as $option)if((string)$option['question_id']===(string)$questionSource['id']){$seedOption=$option;unset($seedOption['id']);$seedOption['question_id']=$seedQuestionId;DB::table('question_options')->insert($seedOption);}
 $before=DB::table('users')->count();$dry=$importer->run($payload,false);$check($dry['status']==='dry_run_pass'&&DB::table('users')->count()===$before&&!\Illuminate\Support\Facades\Schema::hasTable('bacatepat_account_migration_imports'),'Dry-run changed the isolated target.');
 $result=$importer->run($payload,true,['teacher'=>'QaTeacherSecure123','student'=>'QaStudentSecure123']);
 $check($result['status']==='imported','First apply did not import.');
 $teacher=DB::table('users')->where('username','rina.marlina')->first();$studentUser=DB::table('users')->where('username','naufal')->first();
 $check($teacher&&$teacher->role==='guru'&&Hash::check('QaTeacherSecure123',$teacher->password_hash),'Teacher account/password import failed.');
 $check($studentUser&&$studentUser->role==='siswa'&&Hash::check('QaStudentSecure123',$studentUser->password_hash),'Student account/password import failed.');
 $teacherId=$teacher->id;$studentProfile=DB::table('students')->where('user_id',$studentUser->id)->first();$check($studentProfile!==null,'Student profile missing.');
 $sourceUserIds=array_column($payload['tables']['users'],'id');$check(!in_array($teacherId,$sourceUserIds,true)&&!in_array($studentUser->id,$sourceUserIds,true),'QA did not exercise source-to-target user ID remapping.');
 $check(DB::table('classes')->where('teacher_id',$teacherId)->count()===3&&DB::table('classes')->where('teacher_id',$teacherId)->where('id',$seedClass)->count()===1,'Class ownership mapping or duplicate class matching failed.');
 $check(DB::table('materials')->where('teacher_id',$teacherId)->count()===73&&DB::table('materials')->where('id',$seedMaterialId)->count()===1,'Material rows were not preserved or exact duplicate was not reused.');
 $check(DB::table('materials')->where('teacher_id',$teacherId)->where('status','active')->count()===12&&DB::table('materials')->where('teacher_id',$teacherId)->where('status','draft')->count()===61,'Material publication statuses changed.');
 $check(DB::table('questions')->where('teacher_id',$teacherId)->count()===407&&DB::table('questions')->where('id',$seedQuestionId)->count()===1&&DB::table('question_options')->count()===715,'Question bank/answer options incomplete or exact duplicate was not reused.');
 $check(DB::table('diagnostic_tests')->where('teacher_id',$teacherId)->count()===3,'Diagnostic tests not imported.');
 $check(DB::table('practice_attempts')->where('student_id',$studentProfile->id)->count()===23&&DB::table('practice_attempt_answers')->count()===53,'Student practice history mismatch.');
 $check(DB::table('diagnostic_attempts')->where('student_id',$studentProfile->id)->count()===1&&DB::table('diagnostic_attempt_answers')->count()===16,'Diagnostic history mismatch.');
 $check(DB::table('audio_evaluations')->count()===1&&DB::table('voice_recordings')->count()===1,'Private recording/evaluation relation missing.');
 $check(DB::table('users')->where('id',$sentinel)->exists(),'Unrelated target user was changed/deleted.');
 $counts=['users'=>DB::table('users')->count(),'classes'=>DB::table('classes')->count(),'materials'=>DB::table('materials')->count(),'questions'=>DB::table('questions')->count(),'attempts'=>DB::table('practice_attempts')->count()];
 $again=$importer->run($payload,true,['teacher'=>'QaTeacherSecure123','student'=>'QaStudentSecure123']);$check($again['status']==='already_imported'&&$counts===['users'=>DB::table('users')->count(),'classes'=>DB::table('classes')->count(),'materials'=>DB::table('materials')->count(),'questions'=>DB::table('questions')->count(),'attempts'=>DB::table('practice_attempts')->count()],'Repeated import is not idempotent.');
 $check(DB::table('jobs')->count()===0&&DB::table('personal_access_tokens')->count()===0&&DB::table('demo_sessions')->count()===0,'Excluded credentials/jobs/demo rows were imported.');
 $report=['status'=>'PASS','PASS'=>$checks,'source_counts'=>$payload['source_counts'],'new_rows'=>$result['new_rows'],'new_media_files'=>$result['new_media_files'],'id_remapping'=>'verified','idempotent'=>'verified','unrelated_sentinel'=>'preserved'];
}catch(Throwable $e){
 $report=['status'=>'FAIL','checks'=>$checks,'error'=>get_class($e).': '.$e->getMessage()];
}finally{
 try{DB::disconnect('mysql');config(['database.connections.mysql.database'=>$sourceDb]);DB::purge('mysql');DB::statement("DROP DATABASE IF EXISTS `$qa`");$report['qa_database_cleanup']='PASS';}catch(Throwable $e){$report['qa_database_cleanup']='FAIL';$report['cleanup_error']=get_class($e);}
 if(is_dir($mediaRoot)){foreach(new RecursiveIteratorIterator(new RecursiveDirectoryIterator($mediaRoot,FilesystemIterator::SKIP_DOTS),RecursiveIteratorIterator::CHILD_FIRST) as $x){$x->isDir()?@rmdir($x->getPathname()):@unlink($x->getPathname());}@rmdir($mediaRoot);}
}
$resultPath=getenv('BCT_QA_RESULT_PATH');$output=json_encode($report,JSON_UNESCAPED_UNICODE|JSON_THROW_ON_ERROR).PHP_EOL;if($resultPath)file_put_contents($resultPath,$output,LOCK_EX);echo $output;if(($report['status']??'FAIL')!=='PASS'||($report['qa_database_cleanup']??'FAIL')!=='PASS')exit(1);
