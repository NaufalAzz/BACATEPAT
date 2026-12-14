<?php

use App\Services\StudioDraft;

require __DIR__.'/../vendor/autoload.php';
$app = require __DIR__.'/../bootstrap/app.php';
$app->make(Illuminate\Contracts\Console\Kernel::class)->bootstrap();

$result = StudioDraft::inspectProvider();
echo json_encode([
    'chat_endpoint' => StudioDraft::providerEndpoint('chat/completions'),
    'model' => $result['model'],
    'model_status' => $result['model_status'],
    'allowance_status' => $result['allowance_status'],
    'generation' => StudioDraft::providerReady() ? 'ENABLED' : 'HOLD',
], JSON_UNESCAPED_SLASHES | JSON_THROW_ON_ERROR).PHP_EOL;
exit($result['model_status'] === 'available' ? 0 : 2);
