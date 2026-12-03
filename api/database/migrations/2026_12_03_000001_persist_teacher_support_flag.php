<?php
use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;
return new class extends Migration {
    public function up(): void {
        Schema::table('students', function (Blueprint $table) {
            $table->boolean('teacher_support_required')->default(false);
        });
    }
    public function down(): void {
        Schema::table('students', fn (Blueprint $table) => $table->dropColumn('teacher_support_required'));
    }
};
