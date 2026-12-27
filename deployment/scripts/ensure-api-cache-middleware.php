<?php

$path = $argv[1] ?? '';
if ($path === '' || ! is_file($path) || ! is_writable($path)) {
    fwrite(STDERR, "Bootstrap file is missing or not writable.\n");
    exit(2);
}
$source = file_get_contents($path);
if (! is_string($source)) {
    fwrite(STDERR, "Could not read Laravel bootstrap file.\n");
    exit(2);
}
$class = 'App\\Http\\Middleware\\PrivateApiResponses::class';
if (str_contains($source, $class)) {
    fwrite(STDOUT, "API no-store middleware already configured.\n");
    exit(0);
}
$newline = str_contains($source, "\r\n") ? "\r\n" : "\n";
$pattern = '/^([\t ]*)\$middleware->redirectGuestsTo\(/m';
if (preg_match_all($pattern, $source) !== 1) {
    fwrite(STDERR, "Unrecognized bootstrap structure; refusing to modify it.\n");
    exit(3);
}
$updated = preg_replace_callback($pattern, static function ($match) use ($newline) {
    return $match[1].'$middleware->api(append: [App\\Http\\Middleware\\PrivateApiResponses::class]);'.$newline.$match[1].'$middleware->redirectGuestsTo(';
}, $source, 1);
if (! is_string($updated) || file_put_contents($path, $updated) === false) {
    fwrite(STDERR, "Could not update Laravel bootstrap middleware.\n");
    exit(4);
}
fwrite(STDOUT, "API no-store middleware configured.\n");
