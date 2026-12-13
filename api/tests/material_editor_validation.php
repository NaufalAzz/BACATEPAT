<?php

require __DIR__.'/../vendor/autoload.php';
$app=require __DIR__.'/../bootstrap/app.php';
$app->make(\Illuminate\Contracts\Console\Kernel::class)->bootstrap();

use App\Services\MaterialLibrary;

$expected='https://www.youtube-nocookie.com/embed/abcdefghijk';
foreach ([
    'https://www.youtube.com/watch?v=abcdefghijk',
    'https://youtu.be/abcdefghijk',
    'https://www.youtube.com/shorts/abcdefghijk',
    'https://www.youtube-nocookie.com/embed/abcdefghijk',
] as $url) {
    if (MaterialLibrary::safeUrl($url, true) !== $expected) throw new RuntimeException("YouTube URL failed: $url");
}
foreach (['http://youtu.be/abcdefghijk','https://youtube.com.evil.test/watch?v=abcdefghijk','https://127.0.0.1/video'] as $url) {
    try { MaterialLibrary::safeUrl($url, true); throw new RuntimeException("Unsafe URL accepted: $url"); }
    catch (\Symfony\Component\HttpKernel\Exception\HttpException $ignored) {}
}
$original=(object)['title'=>'A','aspect_code'=>'huruf','level'=>1,'status'=>'draft','content_blocks'=>'[]','updated_at'=>'2026-12-13 12:00:00'];
$changed=clone $original;$changed->content_blocks='[{"jenis":"text","teks":"A"}]';
if (MaterialLibrary::revision($original) === MaterialLibrary::revision($changed)) throw new RuntimeException('Material revision unchanged');
echo "Material editor validation PASS\n";
