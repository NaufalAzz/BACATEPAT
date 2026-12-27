<?php

declare(strict_types=1);

use Bacatepat\AccountMigration\AccountMigrationImporter;
use Bacatepat\AccountMigration\PackageCrypto;
use Illuminate\Contracts\Console\Kernel;

require __DIR__.'/../../vendor/autoload.php';
require __DIR__.'/PackageCrypto.php';
require __DIR__.'/AccountMigrationImporter.php';
$keyFile=__DIR__.'/payload.enc';
$mode=$argv[1]??'--dry-run';
if(PHP_VERSION_ID<80300||!extension_loaded('openssl')||!extension_loaded('pdo_mysql')){fwrite(STDERR,"PHP 8.3, OpenSSL, dan PDO MySQL wajib.\n");exit(2);}
if(!in_array($mode,['--dry-run','--apply'],true)){fwrite(STDERR,"Gunakan --dry-run atau --apply.\n");exit(2);}
$passphrase=(string)getenv('BCT_MIGRATION_KEY');
if($passphrase===''){fwrite(STDERR,"Kunci paket harus dimasukkan melalui prompt tersembunyi installer.\n");exit(2);}
try {
    $json=PackageCrypto::decrypt((string)file_get_contents($keyFile),$passphrase);
    $payload=json_decode($json,true,512,JSON_THROW_ON_ERROR);
    $app=require __DIR__.'/../../bootstrap/app.php';$app->make(Kernel::class)->bootstrap();
    $passwords=['teacher'=>(string)getenv('BCT_TEACHER_PASSWORD'),'student'=>(string)getenv('BCT_STUDENT_PASSWORD')];
    if($mode==='--dry-run')$passwords=[];
    $result=(new AccountMigrationImporter)->run($payload,$mode==='--apply',$passwords);
    echo json_encode($result,JSON_UNESCAPED_UNICODE|JSON_UNESCAPED_SLASHES|JSON_THROW_ON_ERROR).PHP_EOL;
}catch(Throwable $e){fwrite(STDERR,'Import dibatalkan: '.$e->getMessage().PHP_EOL);exit(1);}
