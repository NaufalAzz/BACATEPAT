<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('demo_sessions', function (Blueprint $table) {
            $table->uuid('id')->primary();
            $table->string('role', 5);
            $table->unsignedBigInteger('teacher_user_id')->unique();
            $table->unsignedBigInteger('student_user_id')->unique();
            $table->timestamp('expires_at')->index();
            $table->timestamps();
        });
    }

    public function down(): void
    {
        if (Schema::hasTable('demo_sessions')) {
            if (DB::table('demo_sessions')->exists()) {
                throw new RuntimeException('Bersihkan ruang demo sebelum membatalkan migrasi.');
            }
            Schema::drop('demo_sessions');
        }
    }
};
