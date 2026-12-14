<?php

use App\Models\User;
use Illuminate\Contracts\Http\Kernel;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Auth;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Http;

require __DIR__.'/../vendor/autoload.php';
$app = require __DIR__.'/../bootstrap/app.php';
$kernel = $app->make(\Illuminate\Contracts\Console\Kernel::class);
$kernel->bootstrap();
if (DB::connection()->getDatabaseName() !== 'bacatepat') throw new RuntimeException('Production draft source unavailable.');
$source = DB::table('ai_draft_requests')->where('kind', 'materi')->where('status', 'succeeded')->orderByDesc('id')->first();
if (!$source || json_decode($source->result_ids ?? '[]', true)) throw new RuntimeException('Reusable unsaved material draft unavailable.');
$sourcePayload = json_decode($source->result_payload, true, flags: JSON_THROW_ON_ERROR);
$qa = 'bacatepat_qa_studio_20261215';
config(['database.connections.mysql.database' => $qa, 'cache.default' => 'array', 'learning_audio.enabled' => false,
    'services.studio.enabled' => false, 'services.studio.live_approved' => false, 'services.studio.key' => null]);
DB::purge('mysql');
if (DB::connection()->getDatabaseName() !== $qa || DB::table('materials')->exists()) throw new RuntimeException('Isolated empty QA database required.');
Http::preventStrayRequests();
$checks = 0;
$check = function (bool $condition, string $message) use (&$checks): void {
    if (!$condition) throw new RuntimeException($message);
    $checks++;
};
DB::beginTransaction();
try {
    $teacher = DB::table('users')->insertGetId(['name' => 'Guru QA Studio', 'username' => 'qa.studio.owner', 'password_hash' => bcrypt('qa-only'), 'role' => 'guru']);
    $other = DB::table('users')->insertGetId(['name' => 'Guru QA Lain', 'username' => 'qa.studio.other', 'password_hash' => bcrypt('qa-only'), 'role' => 'guru']);
    $studentUser = DB::table('users')->insertGetId(['name' => 'Siswa QA Studio', 'username' => 'qa.studio.student', 'password_hash' => bcrypt('qa-only'), 'role' => 'siswa']);
    $foreignUser = DB::table('users')->insertGetId(['name' => 'Siswa QA Lain', 'username' => 'qa.studio.foreign', 'password_hash' => bcrypt('qa-only'), 'role' => 'siswa']);
    $class = DB::table('classes')->insertGetId(['teacher_id' => $teacher, 'name' => 'Kelas QA 1', 'grade' => 1, 'school_year' => '2026/2027']);
    $foreignClass = DB::table('classes')->insertGetId(['teacher_id' => $other, 'name' => 'Kelas QA 2', 'grade' => 1, 'school_year' => '2026/2027']);
    DB::table('students')->insert(['user_id' => $studentUser, 'current_class_id' => $class, 'guardian_name' => 'Wali QA']);
    DB::table('students')->insert(['user_id' => $foreignUser, 'current_class_id' => $foreignClass, 'guardian_name' => 'Wali QA']);
    $id = DB::table('ai_draft_requests')->insertGetId(['teacher_id' => $teacher, 'kind' => 'materi', 'status' => 'succeeded',
        'parameters' => $source->parameters, 'result_payload' => $source->result_payload, 'created_at' => now(), 'updated_at' => now()]);
    $tokens = [];
    foreach ([$teacher, $other, $studentUser, $foreignUser] as $userId) $tokens[$userId] = User::findOrFail($userId)->createToken('studio-isolated-qa')->plainTextToken;
    $call = function (int $userId, string $method, string $path, array $body = []) use ($app, $tokens): array {
        Auth::forgetGuards();
        $request = Request::create('/api/v1/'.$path, $method, $body, [], [], ['HTTP_ACCEPT' => 'application/json', 'HTTP_AUTHORIZATION' => 'Bearer '.$tokens[$userId]]);
        $response = $app->make(Kernel::class)->handle($request);
        return [$response->getStatusCode(), json_decode($response->getContent(), true)];
    };
    [$code, $preview] = $call($teacher, 'GET', "guru/ai/permintaan/$id");
    $check($code === 200 && $preview['data']['items'] === $sourcePayload['items'], 'Stored provider output unavailable in preview.');
    $check(($preview['data']['usage'] ?? null) === ($sourcePayload['usage'] ?? null), 'Provider token counts missing from preview.');
    [$code] = $call($other, 'GET', "guru/ai/permintaan/$id");
    $check($code === 404, 'Other teacher can access draft.');
    $item = $preview['data']['items'][0];
    $item['judul'] = 'QA '.$item['judul'];
    $item['blok'][0]['teks'] .= ' Coba baca perlahan.';
    [$code, $saved] = $call($teacher, 'POST', "guru/ai/permintaan/$id/simpan", ['items' => [$item]]);
    $materialId = $saved['data']['ids'][0] ?? null;
    $check($code === 200 && is_int($materialId), 'Edited draft was not saved.');
    $stored = DB::table('materials')->find($materialId);
    $check($stored->status === 'draft' && $stored->teacher_id === $teacher && $stored->ai_generated == 1
        && json_decode($stored->content_blocks, true)[0]['teks'] === $item['blok'][0]['teks'], 'Edited content or draft status changed unexpectedly.');
    [$code, $again] = $call($teacher, 'POST', "guru/ai/permintaan/$id/simpan", ['items' => [$item]]);
    $check($code === 200 && $again['data']['already_saved'] && $again['data']['ids'] === [$materialId], 'Duplicate save created another record.');
    [$code, $reopened] = $call($teacher, 'GET', "guru/ai/permintaan/$id");
    $check($code === 200 && $reopened['data']['result_ids'] === [$materialId]
        && ($reopened['data']['usage'] ?? null) === ($sourcePayload['usage'] ?? null), 'Saved history lost IDs or token usage.');
    [$code, $history] = $call($teacher, 'GET', 'guru/ai/permintaan');
    $check($code === 200 && ($history['data'][0]['id'] ?? null) === $id, 'Saved request absent from history.');
    [$code, $detail] = $call($teacher, 'GET', "guru/materi/$materialId");
    $check($code === 200 && $detail['data']['status'] === 'draft', 'Editor cannot open draft.');
    [$code] = $call($studentUser, 'GET', "siswa/materi/$materialId");
    $check($code === 404, 'Student can access unpublished draft.');
    $edit = ['judul' => 'QA Huruf A siap belajar', 'aspek' => 'huruf', 'tingkat_kesulitan' => 1,
        'deskripsi' => $item['deskripsi'], 'tujuan' => $item['tujuan'], 'status' => 'draft',
        'kelas' => [$class], 'blok' => $item['blok'], 'revision' => $detail['data']['revision']];
    [$code] = $call($teacher, 'PUT', "guru/materi/$materialId", $edit);
    $check($code === 200 && DB::table('material_classes')->where('material_id', $materialId)->where('class_id', $class)->exists(), 'Editor update or class selection failed.');
    [$code] = $call($teacher, 'PATCH', "guru/materi/$materialId/status", ['status' => 'aktif']);
    $check($code === 200 && DB::table('materials')->find($materialId)->status === 'active', 'QA publication failed.');
    [$code] = $call($studentUser, 'GET', "siswa/materi/$materialId");
    $check($code === 200, 'Authorized student cannot access published QA material.');
    [$code] = $call($foreignUser, 'GET', "siswa/materi/$materialId");
    $check($code === 404, 'Foreign class can access published QA material.');
    echo "Studio existing-result QA: $checks PASS; production untouched; no provider request.\n";
} finally {
    DB::rollBack();
    Auth::forgetGuards();
}
