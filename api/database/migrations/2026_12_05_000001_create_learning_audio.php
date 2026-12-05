<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration {
    public function up(): void
    {
        Schema::create('learning_audio', function (Blueprint $t) {
            $t->string('hash', 64)->primary();
            $t->longText('text');
            $t->string('status', 24)->default('pending')->index();
            $t->string('error_code', 40)->nullable();
            $t->timestamp('available_at')->nullable();
            $t->timestamp('queued_at')->nullable();
            $t->string('lease', 36)->nullable();
            $t->timestamp('lease_until')->nullable();
            $t->timestamps();
        });
        Schema::create('learning_audio_quota', function (Blueprint $t) {
            $t->unsignedTinyInteger('id')->primary();
            $t->date('day');
            $t->unsignedInteger('requests')->default(0);
            $t->json('recent');
            $t->timestamp('blocked_until')->nullable();
        });
        // Ten approved preview requests consumed the December 5 Pacific-day quota.
        DB::table('learning_audio_quota')->insert(['id' => 1, 'day' => '2026-12-05', 'requests' => 10, 'recent' => '[]']);
    }

    public function down(): void
    {
        Schema::dropIfExists('learning_audio');
        Schema::dropIfExists('learning_audio_quota');
    }
};
