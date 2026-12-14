<?php

use App\Services\StudioDraft;
use Illuminate\Support\Facades\Http;

require __DIR__.'/../vendor/autoload.php';
$app = require __DIR__.'/../bootstrap/app.php';
$app->make(Illuminate\Contracts\Console\Kernel::class)->bootstrap();

config(['services.studio.enabled' => true, 'services.studio.live_approved' => false,
    'services.studio.key' => 'mock-only', 'services.studio.url' => 'https://api.aivokey.dev/v1',
    'services.studio.model' => 'deepseek-v4.1-flash']);
Http::preventStrayRequests();
$check = static function (bool $condition, string $message): void {
    if (!$condition) throw new RuntimeException($message);
};
$check(StudioDraft::providerEndpoint('chat/completions') === 'https://api.aivokey.dev/v1/chat/completions', 'Chat endpoint duplicated /v1.');
$check(!StudioDraft::providerReady(), 'Generation must remain HOLD without live approval.');
$modelStatus = 200;
$modelList = [['id' => 'deepseek-v4.1-flash'], ['id' => 'deepseek-v4-pro']];
$keyStatus = 200;
Http::fake([
    'https://api.aivokey.dev/v1/models' => function () use (&$modelStatus, &$modelList) {
        return Http::response($modelStatus === 200 ? ['data' => $modelList] : ['error' => ['code' => 'invalid_api_key']], $modelStatus);
    },
    'https://api.aivokey.dev/v1/key' => function () use (&$keyStatus) {
        return Http::response($keyStatus === 200 ? ['mode' => 'payg', 'balance_micro' => '100'] : ['error' => ['code' => 'insufficient_scope']], $keyStatus);
    },
]);
$result = StudioDraft::inspectProvider();
$check($result['model_status'] === 'available' && $result['allowance_status'] === 'available', 'Read-only model and allowance discovery failed.');
$check(Http::recorded()->count() === 2, 'Unexpected provider calls.');
$modelList = [['id' => 'other-model']];
$result = StudioDraft::inspectProvider();
$check($result['model_status'] === 'unavailable', 'Missing model must not be treated as available.');
$modelStatus = 401;
$result = StudioDraft::inspectProvider();
$check($result['model_status'] === 'authentication_failed' && $result['allowance_status'] === 'not_checked', 'Authentication failure not classified.');
$modelStatus = 200;
$modelList = [['id' => 'deepseek-v4.1-flash']];
$keyStatus = 403;
$result = StudioDraft::inspectProvider();
$check($result['model_status'] === 'available' && $result['allowance_status'] === 'unavailable_for_key', 'Missing usage scope must remain explicit.');
config(['services.studio.url' => 'https://api.aivokey.dev/v1/v1']);
$check(StudioDraft::providerEndpoint('chat/completions') === null, 'Duplicated /v1 must be rejected.');
config(['services.studio.url' => 'https://api.aivokey.dev']);
$check(StudioDraft::providerEndpoint('chat/completions') === null, 'AivoKey base URL without /v1 must be rejected.');
$check(StudioDraft::tokenUsage(['usage' => ['prompt_tokens' => 11, 'completion_tokens' => 7]]) === ['input_tokens' => 11, 'output_tokens' => 7], 'Reported tokens not preserved.');
$check(StudioDraft::tokenUsage(['usage' => ['prompt_tokens' => '11']]) === ['input_tokens' => null, 'output_tokens' => null], 'Unknown usage must not be fabricated.');
$check(StudioDraft::allowanceStatus(['mode' => 'payg', 'balance_micro' => '0', 'free_tokens' => []], 'deepseek-v4.1-flash') === 'exhausted', 'Known exhausted payg balance must be reported.');
$check(StudioDraft::providerError(402, 'model_allowance_exhausted') === 'allowance_exhausted', 'Allowance error not classified.');
echo "Studio provider mock checks PASS; no live generation.\n";
