<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration {
    public function up(): void
    {
        Schema::table('voice_recordings', function (Blueprint $table) {
            $table->timestamp('retention_notified_at')->nullable();
            $table->date('retention_notice_for')->nullable();
            $table->unsignedSmallInteger('retention_notice_days')->nullable();
        });
    }

    public function down(): void
    {
        foreach (['retention_notified_at', 'retention_notice_for', 'retention_notice_days'] as $column) {
            if (Schema::hasColumn('voice_recordings', $column)) {
                Schema::table('voice_recordings', fn (Blueprint $table) => $table->dropColumn($column));
            }
        }
    }
};
