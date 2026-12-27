<?php
declare(strict_types=1);
require __DIR__.'/PackageCrypto.php';
$mode=$argv[1]??'';$input=$argv[2]??'';$output=$argv[3]??'';$key=(string)getenv('BCT_MIGRATION_KEY');
if(!in_array($mode,['encrypt','decrypt'],true)||$input===''||$output===''||$key===''){fwrite(STDERR,"Usage: crypto-cli.php encrypt|decrypt input output (key via hidden environment prompt)\n");exit(2);}
try{$bytes=(string)file_get_contents($input);$result=$mode==='encrypt'?Bacatepat\AccountMigration\PackageCrypto::encrypt($bytes,$key):Bacatepat\AccountMigration\PackageCrypto::decrypt($bytes,$key);if(file_put_contents($output,$result,LOCK_EX)!==strlen($result))throw new RuntimeException('Output write failed');@chmod($output,0600);echo "Payload integrity operation passed.\n";}catch(Throwable $e){fwrite(STDERR,'Payload operation failed: '.$e->getMessage()."\n");exit(1);}
