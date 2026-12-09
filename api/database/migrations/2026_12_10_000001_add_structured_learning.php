<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('materials', function (Blueprint $t) {
            $t->text('description')->nullable();
            $t->text('objectives')->nullable();
            $t->unsignedSmallInteger('estimated_minutes')->nullable();
            $t->json('content_blocks')->nullable();
            $t->string('cover_attachment_id', 36)->nullable();
        });
        Schema::create('material_classes', function (Blueprint $t) {
            $t->foreignId('material_id')->constrained('materials')->cascadeOnDelete();
            $t->foreignId('class_id')->constrained('classes')->restrictOnDelete();
            $t->primary(['material_id', 'class_id']);
        });
        Schema::create('material_completions', function (Blueprint $t) {
            $t->foreignId('material_id')->constrained('materials')->restrictOnDelete();
            $t->foreignId('student_id')->constrained('students')->restrictOnDelete();
            $t->timestamp('completed_at');
            $t->primary(['material_id', 'student_id']);
        });
        Schema::create('learning_attachments', function (Blueprint $t) {
            $t->uuid('id')->primary();
            $t->foreignId('teacher_id')->constrained('users')->restrictOnDelete();
            $t->string('path');
            $t->string('name');
            $t->string('mime', 100);
            $t->unsignedBigInteger('size');
            $t->timestamp('created_at')->useCurrent();
        });
        foreach (['questions', 'practice_attempt_answers', 'diagnostic_attempt_answers'] as $table) {
            DB::statement("ALTER TABLE `$table` MODIFY question_type ENUM('multiple_choice','oral_reading','short_answer','essay','audio_comprehension','word_arrangement','matching','true_false') NOT NULL");
            Schema::table($table, function (Blueprint $t) use ($table) {
                $t->json($table === 'questions' ? 'assessment' : 'assessment_snapshot')->nullable();
                if ($table !== 'questions') {
                    $t->longText('response_text')->nullable();
                    $t->text('teacher_feedback')->nullable();
                    $t->unsignedInteger('response_version')->default(0);
                }
            });
        }
        Schema::create('assignments', function (Blueprint $t) {
            $t->id();
            $t->foreignId('teacher_id')->constrained('users')->restrictOnDelete();
            $t->foreignId('class_id')->constrained('classes')->restrictOnDelete();
            $t->foreignId('material_id')->nullable()->constrained('materials')->restrictOnDelete();
            $t->string('title', 150);
            $t->text('instructions')->nullable();
            $t->string('status', 20)->default('draft');
            $t->dateTime('publish_at')->nullable();
            $t->dateTime('deadline_at')->nullable();
            $t->unsignedSmallInteger('duration_minutes')->nullable();
            $t->unsignedSmallInteger('attempt_limit')->default(1);
            $t->boolean('allow_late')->default(false);
            $t->boolean('randomize')->default(false);
            $t->string('result_visibility', 20)->default('published');
            $t->timestamps();
            $t->index(['class_id', 'status', 'publish_at']);
        });
        Schema::create('assignment_students', function (Blueprint $t) {
            $t->foreignId('assignment_id')->constrained('assignments')->cascadeOnDelete();
            $t->foreignId('student_id')->constrained('students')->restrictOnDelete();
            $t->primary(['assignment_id', 'student_id']);
        });
        Schema::create('assignment_questions', function (Blueprint $t) {
            $t->id();
            $t->foreignId('assignment_id')->constrained('assignments')->cascadeOnDelete();
            $t->foreignId('question_id')->constrained('questions')->restrictOnDelete();
            $t->unsignedSmallInteger('position');
            $t->decimal('points', 7, 2)->default(1);
            $t->json('snapshot');
            $t->unique(['assignment_id', 'question_id']);
            $t->unique(['assignment_id', 'position']);
        });
        Schema::table('practice_attempts', function (Blueprint $t) {
            $t->foreignId('assignment_id')->nullable()->constrained('assignments')->restrictOnDelete();
            $t->dateTime('expires_at')->nullable();
            $t->dateTime('assessment_published_at')->nullable();
            $t->boolean('is_late')->default(false);
        });
    }

    public function down(): void
    {
        // A rollback must not silently discard materials, submissions or assessments.
        throw new RuntimeException('Rollback memerlukan backup dan rencana pemulihan data pembelajaran.');
    }
};
