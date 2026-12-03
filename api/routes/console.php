<?php

use Illuminate\Support\Facades\Artisan;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Schedule;
use Illuminate\Support\Facades\Validator;

Artisan::command('rekaman:retensi {--dry-run} {--execute} {--notify}', function () {
    if ($this->option('dry-run') && ($this->option('execute') || $this->option('notify'))) {
        $this->error('Use dry-run alone; it never sends notifications or deletes files.');
        return 1;
    }
    try {
        $report = app(\App\Services\RecordingRetention::class)->run((bool) $this->option('execute'), (bool) $this->option('notify'));
        $this->line(json_encode($report, JSON_THROW_ON_ERROR));
        return 0;
    } catch (\Throwable $error) {
        $this->error($error->getMessage());
        return 1;
    }
})->purpose('Preview retention by default; approved execution requires explicit flags.');

$retentionCommand = 'rekaman:retensi';
if (config('recordings.policy_approved') === true) {
    if (config('recordings.delete_enabled') === true) $retentionCommand .= ' --execute';
    if (config('recordings.notify_enabled') === true) $retentionCommand .= ' --notify';
}
Schedule::command($retentionCommand)->daily()->withoutOverlapping();

Artisan::command('release:check', function () {
    $issues = app(\App\Services\ProductionConfiguration::class)->issues();
    $this->line(json_encode(['ready' => !$issues, 'issues' => $issues], JSON_THROW_ON_ERROR));
    return $issues ? 1 : 0;
})->purpose('Validate production configuration without disclosing secrets or changing data.');

Artisan::command('guru:buat {username} {nama}', function () {
    $password = $this->secret('Kata sandi awal (minimal 8 karakter)');
    $input = ['username' => $this->argument('username'), 'name' => $this->argument('nama'), 'password' => $password];
    $validator = Validator::make($input, [
        'username' => 'required|string|max:50|unique:users', 'name' => 'required|string|max:100', 'password' => 'required|string|min:8|max:72',
    ]);
    if ($validator->fails()) {
        $this->error($validator->errors()->first());

        return 1;
    }
    if ($password !== $this->secret('Ulangi kata sandi awal')) {
        $this->error('Kata sandi berbeda.');

        return 1;
    }
    DB::table('users')->insert(['username' => $input['username'], 'name' => $input['name'], 'role' => 'guru',
        'password_hash' => Hash::make($password)]);
    $this->info('Akun guru dibuat.');

    return 0;
})->purpose('Buat akun guru melalui terminal server.');
