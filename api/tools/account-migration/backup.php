<?php
declare(strict_types=1);
use Illuminate\Contracts\Console\Kernel;
umask(0077);
require __DIR__.'/../../vendor/autoload.php';$app=require __DIR__.'/../../bootstrap/app.php';$app->make(Kernel::class)->bootstrap();
$cfg=config('database.connections.'.config('database.default'));$dir=storage_path('app/private/account-migration-backups');if(!is_dir($dir)&&!mkdir($dir,0700,true)&&!is_dir($dir))throw new RuntimeException('Could not create private backup directory.');
$quote=static fn($v)=>'"'.str_replace(["\\","\"","\n","\r"],["\\\\","\\\"","\\n","\\r"],(string)$v).'"';
$opt="[client]\n".'host='.$quote($cfg['host']??'127.0.0.1')."\n".'port='.$quote($cfg['port']??3306)."\n".'user='.$quote($cfg['username']??'')."\n".'password='.$quote($cfg['password']??'')."\n";
if(!empty($cfg['unix_socket']))$opt.='socket='.$quote($cfg['unix_socket'])."\n";
$cnf=$dir.DIRECTORY_SEPARATOR.'.my-'.bin2hex(random_bytes(8)).'.cnf';file_put_contents($cnf,$opt,LOCK_EX);@chmod($cnf,0600);
$path=$dir.DIRECTORY_SEPARATOR.'pre-account-import-'.gmdate('Ymd-His').'.sql';$bin=getenv('BCT_MYSQLDUMP')?:'mysqldump';
$cmd=[$bin,'--defaults-extra-file='.$cnf,'--single-transaction','--skip-lock-tables','--no-tablespaces','--routines','--triggers','--databases',(string)$cfg['database']];
$pipes=[];$proc=proc_open($cmd,[0=>['pipe','r'],1=>['file',$path,'w'],2=>['pipe','w']],$pipes,null,null,['bypass_shell'=>true]);if(!is_resource($proc)){@unlink($cnf);throw new RuntimeException('Could not start mysqldump.');}fclose($pipes[0]);$error=stream_get_contents($pipes[2]);fclose($pipes[2]);$status=proc_close($proc);@unlink($cnf);if($status!==0||!is_file($path)||filesize($path)<100){@unlink($path);throw new RuntimeException('Database backup failed; import was not started. Check that mysqldump exists and the database account can read all BACATEPAT tables.');}@chmod($path,0600);echo json_encode(['backup'=>$path,'bytes'=>filesize($path)],JSON_UNESCAPED_SLASHES|JSON_THROW_ON_ERROR).PHP_EOL;
