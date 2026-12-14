<?php

use App\Http\Controllers\ClassController;
use Illuminate\Http\Request;
use Illuminate\Validation\ValidationException;

require __DIR__.'/../vendor/autoload.php';
$app = require __DIR__.'/../bootstrap/app.php';
$app->make(\Illuminate\Contracts\Console\Kernel::class)->bootstrap();

foreach (['2025/2024', '2025/2027'] as $schoolYear) {
    $request = Request::create('/api/v1/guru/kelas', 'POST', [
        'nama_kelas' => 'Kelas QA', 'tingkat' => 1, 'tahun_ajaran' => $schoolYear,
    ]);
    try {
        (new ClassController)->save($request);
        throw new RuntimeException("Invalid school year accepted: $schoolYear");
    } catch (ValidationException $error) {
        if (!isset($error->errors()['tahun_ajaran'])) {
            throw new RuntimeException("Wrong validation field for $schoolYear");
        }
    }
}
echo "Class year validation PASS (no database writes)\n";
