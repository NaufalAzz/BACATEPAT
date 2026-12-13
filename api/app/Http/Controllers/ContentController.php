<?php

namespace App\Http\Controllers;

use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\Rule;

class ContentController
{
    private function owned(string $table, Request $request)
    {
        return DB::table($table)->where('teacher_id', $request->user()->id);
    }

    public function materialDetail(Request $request, int $id)
    {
        $material = $this->owned('materials', $request)->where('id', $id)->firstOrFail();
        $material->kelas = DB::table('material_classes')->where('material_id', $id)->pluck('class_id');
        $material->revision = \App\Services\MaterialLibrary::revision($material, $material->kelas);
        return ['data' => $material];
    }

    public function deleteQuestion(Request $request, int $id)
    {
        return DB::transaction(function () use ($request, $id) {
            $owned = $this->owned('questions', $request)->where('id', $id);
            $owned->lockForUpdate()->firstOrFail();
            abort_if($this->questionReferenced($id), 409, 'Soal ini sudah dipakai.');
            foreach (['diagnostic_test_questions', 'diagnostic_attempt_answers', 'practice_attempt_answers'] as $table) {
                abort_if(DB::table($table)->where('question_id', $id)->exists(), 409, 'Soal ini sudah dipakai.');
            }
            $owned->delete();

            return ['success' => true];
        });
    }

    public function materials(Request $request)
    {
        $query = $this->owned('materials', $request);
        $filters = $request->validate(['q' => 'sometimes|string|max:150', 'status' => 'sometimes|in:aktif,arsip,draft', 'aspek' => 'sometimes|exists:learning_aspects,code', 'tingkat' => 'sometimes|integer|between:1,3', 'urut' => 'sometimes|in:terbaru,terlama,judul_az,judul_za', 'kelas_id' => ['sometimes','integer',Rule::exists('classes','id')->where('teacher_id',$request->user()->id)]]);
        if (!empty($filters['q'])) $query->where('title', 'like', '%'.$filters['q'].'%');
        if (isset($filters['status'])) {
            $query->where('status', ['aktif' => 'active', 'arsip' => 'archived', 'draft' => 'draft'][$filters['status']]);
        }
        foreach (['aspek' => 'aspect_code', 'tingkat' => 'level'] as $key => $column) {
            if (isset($filters[$key])) {
                $query->where($column, $filters[$key]);
            }
        }
        if (isset($filters['kelas_id'])) $query->where(function ($visible) use ($filters) {
            $visible->whereNotExists(fn ($sub) => $sub->selectRaw('1')->from('material_classes')->whereColumn('material_id','materials.id'))
                ->orWhereExists(fn ($sub) => $sub->selectRaw('1')->from('material_classes')->whereColumn('material_id','materials.id')->where('class_id',$filters['kelas_id']));
        });

        switch ($filters['urut'] ?? 'terbaru') {
            case 'terlama': $query->orderBy('id'); break;
            case 'judul_az': $query->orderBy('title')->orderBy('id'); break;
            case 'judul_za': $query->orderByDesc('title')->orderByDesc('id'); break;
            default: $query->orderByDesc('id');
        }
        return $query->paginate(30);
    }

    public function material(Request $request, ?int $id = null)
    {
        $created = $id === null;
        $id = app(\App\Services\MaterialLibrary::class)->save($request, $id);
        return response()->json(['data' => ['id' => $id]], $created ? 201 : 200);
    }

    public function materialStatus(Request $request, int $id)
    {
        $data = $request->validate(['status' => 'required|in:aktif,arsip']);
        $owned = $this->owned('materials', $request)->where('id', $id);
        abort_unless($owned->exists(), 404);
        $owned->update(['status' => $data['status'] === 'aktif' ? 'active' : 'archived']);

        return ['success' => true];
    }

    public function questions(Request $request)
    {
        $query = $this->owned('questions', $request);
        $filters=$request->validate(['q'=>'sometimes|string|max:150','tipe'=>'sometimes|in:multiple_choice,oral_reading,short_answer,essay,audio_comprehension,word_arrangement,matching,true_false','aspek'=>'sometimes|exists:learning_aspects,code','tingkat_kesulitan'=>'sometimes|integer|between:1,3','status_review'=>'sometimes|in:draft,approved,rejected,inactive','penggunaan'=>'sometimes|in:practice,diagnostic,both']);
        if (!empty($filters['q'])) $query->where(function ($search) use ($filters) {
            $term='%'.$filters['q'].'%';
            $search->where('prompt','like',$term)->orWhere('stimulus_text','like',$term);
        });
        if (!empty($filters['aspek'])) $query->where('aspect_code',$filters['aspek']);
        if (!empty($filters['tingkat_kesulitan'])) $query->where('level',$filters['tingkat_kesulitan']);
        if ($request->filled('penggunaan')) {
            $query->whereIn('usage_scope', [$request->query('penggunaan'), 'both']);
        }
        $typeQuery=clone $query;
        if ($request->filled('status_review')) $typeQuery->where('review_status',$request->query('status_review'));
        $typeCounts=$typeQuery->select('question_type')->selectRaw('COUNT(*) as total')
            ->groupBy('question_type')->pluck('total','question_type');
        if (!empty($filters['tipe'])) $query->where('question_type',$filters['tipe']);
        $statusCounts=(clone $query)->select('review_status')->selectRaw('COUNT(*) as total')
            ->groupBy('review_status')->pluck('total','review_status');
        if ($request->filled('status_review')) {
            $query->where('review_status', $request->query('status_review'));
        }
        $questions = $query->orderByDesc('id')->paginate(30);
        $options = DB::table('question_options')->whereIn('question_id', $questions->pluck('id'))->orderBy('position')
            ->get(['question_id', 'option_text', 'is_correct'])->groupBy('question_id');
        foreach ($questions as $question) {
            $question->options = $options->get($question->id, collect());
        }

        return response()->json(array_merge($questions->toArray(), ['status_counts'=>$statusCounts, 'type_counts'=>$typeCounts]));
    }

    public function questionDetail(Request $request, int $id)
    {
        $row=$this->owned('questions',$request)->where('id',$id)->firstOrFail();
        $row->options=DB::table('question_options')->where('question_id',$id)->orderBy('position')->get(['option_text','is_correct']);
        return ['data'=>$row];
    }

    public function question(Request $request, ?int $id = null)
    {
        if (\Illuminate\Support\Facades\Schema::hasColumn('questions', 'assessment')) {
            $created = $id === null;
            $id = app(\App\Services\QuestionAssessment::class)->save($request, $id);
            return response()->json(['data' => ['id' => $id]], $created ? 201 : 200);
        }
        $data = $request->validate(['aspek' => 'required|exists:learning_aspects,code', 'tingkat_kesulitan' => 'required|integer|between:1,3',
            'tipe' => 'required|in:pilihan_ganda,baca_lisan', 'penggunaan' => 'required|in:diagnostik,latihan,keduanya',
            'stimulus' => 'nullable|string|max:2000', 'petunjuk' => 'nullable|string|max:4000', 'umpan_balik' => 'nullable|string|max:4000',
            'pertanyaan' => 'required|string|max:10000', 'opsi_jawaban' => 'required_if:tipe,pilihan_ganda|array|min:2|max:10',
            'opsi_jawaban.*' => 'required|string|max:500|distinct', 'kunci_jawaban' => 'required_if:tipe,pilihan_ganda|string|max:500',
            'teks_target' => 'required_if:tipe,baca_lisan|string|max:500',
            'materi_id' => ['nullable', 'integer', Rule::exists('materials', 'id')->where('teacher_id', $request->user()->id)]]);
        $oral = $data['tipe'] === 'baca_lisan';
        abort_if(! $oral && ! in_array($data['kunci_jawaban'], $data['opsi_jawaban'], true), 422, 'Kunci harus ada di opsi.');

        return DB::transaction(function () use ($data, $request, $oral, $id) {
            $create = $id === null;
            $values = ['teacher_id' => $request->user()->id, 'aspect_code' => $data['aspek'],
                'stimulus_text' => $data['stimulus'] ?? null, 'hint' => $data['petunjuk'] ?? null, 'explanation' => $data['umpan_balik'] ?? null,
                'material_id' => $data['materi_id'] ?? null, 'level' => $data['tingkat_kesulitan'], 'prompt' => $data['pertanyaan'],
                'question_type' => $oral ? 'oral_reading' : 'multiple_choice', 'target_text' => $oral ? $data['teks_target'] : null,
                'usage_scope' => ['diagnostik' => 'diagnostic', 'latihan' => 'practice', 'keduanya' => 'both'][$data['penggunaan']]];
            if ($create) {
                $id = DB::table('questions')->insertGetId($values);
            } else {
                $owned = $this->owned('questions', $request)->where('id', $id);
                $owned->lockForUpdate()->firstOrFail();
                if ($this->questionReferenced($id)) {
                    $id = DB::table('questions')->insertGetId($values);
                } else {
                    $owned->update($values + ['review_status' => 'draft', 'reviewed_at' => null, 'reviewed_by_teacher_id' => null]);
                    DB::table('question_options')->where('question_id', $id)->delete();
                }
            }
            if (! $oral) {
                foreach (array_values($data['opsi_jawaban']) as $index => $text) {
                    DB::table('question_options')->insert(['question_id' => $id, 'position' => $index + 1, 'option_text' => $text, 'is_correct' => $text === $data['kunci_jawaban']]);
                }
            }

            app(\App\Services\LearningNarration::class)->sync('question', $id);

            return response()->json(['data' => ['id' => $id]], $create ? 201 : 200);
        });
    }

    private function questionReferenced(int $id): bool
    {
        if (\Illuminate\Support\Facades\Schema::hasTable('assignment_questions') && DB::table('assignment_questions')->where('question_id', $id)->exists()) return true;
        foreach (['diagnostic_test_questions', 'diagnostic_attempt_answers', 'practice_attempt_answers'] as $table) {
            if (DB::table($table)->where('question_id', $id)->exists()) return true;
        }
        return false;
    }

    public function review(Request $request, int $id)
    {
        $data = $request->validate(['status_review' => 'required|in:disetujui,ditolak,nonaktif,draf']);
        return DB::transaction(function () use ($request, $id, $data) {
            $question = $this->owned('questions', $request)->where('id', $id);
            $row = $question->lockForUpdate()->firstOrFail();
            $status = ['disetujui'=>'approved','ditolak'=>'rejected','nonaktif'=>'inactive','draf'=>'draft'][$data['status_review']];
            $values = ['review_status' => $status, 'reviewed_at' => now(), 'reviewed_by_teacher_id' => $request->user()->id];
            if ($this->questionReferenced($id) && $row->review_status !== $status) {
                $copy = (array) $row;
                unset($copy['id'], $copy['created_at'], $copy['updated_at']);
                $newId = DB::table('questions')->insertGetId(array_replace($copy, $values));
                foreach (DB::table('question_options')->where('question_id', $id)->get() as $option) {
                    $copy = (array) $option; unset($copy['id']); $copy['question_id'] = $newId;
                    DB::table('question_options')->insert($copy);
                }
                app(\App\Services\LearningNarration::class)->sync('question', $newId);
                return ['success' => true, 'data' => ['id' => $newId]];
            }
            $question->update($values);
            return ['success' => true, 'data' => ['id' => $id]];
        });
    }

    public function tests(Request $request)
    {
        $query = $this->owned('diagnostic_tests', $request);
        if ($request->filled('kelas_id')) {
            $query->where('class_id', $request->integer('kelas_id'));
        }

        return $query->orderByDesc('id')->paginate(30);
    }

    public function testDetail(Request $request, int $id)
    {
        $test = $this->owned('diagnostic_tests', $request)->where('id', $id)->firstOrFail();
        $test->soal = DB::table('diagnostic_test_questions as t')->join('questions as q', 'q.id', '=', 't.question_id')
            ->where('t.diagnostic_test_id', $id)->orderBy('t.position')->get(['t.question_id', 'q.aspect_code']);

        return ['data' => $test];
    }

    public function createTest(Request $request, ?int $id = null)
    {
        $data = $request->validate(['judul' => 'required|string|max:150', 'kelas_id' => ['required', 'integer',
            Rule::exists('classes', 'id')->where('teacher_id', $request->user()->id)], 'soal' => 'required|array|min:1|max:100',
            'soal.*.soal_id' => 'required|integer|distinct', 'soal.*.urutan' => 'required|integer|between:1,100|distinct']);

        return DB::transaction(function () use ($data, $request, $id) {
            $create = $id === null;
            $ids = array_column($data['soal'], 'soal_id');
            $questions = $this->owned('questions', $request)->whereIn('id', $ids)->where('review_status', 'approved')
                ->whereIn('usage_scope', ['diagnostic', 'both'])->lockForUpdate()->get();
            abort_if($questions->count() !== count($ids), 422, 'Pilih soal diagnostik yang sudah disetujui.');
            $values = ['teacher_id' => $request->user()->id, 'class_id' => $data['kelas_id'], 'title' => $data['judul']];
            if ($create) {
                $id = DB::table('diagnostic_tests')->insertGetId($values);
            } else {
                $owned = $this->owned('diagnostic_tests', $request)->where('id', $id);
                abort_unless($owned->lockForUpdate()->firstOrFail()->status === 'draft', 409, 'Hanya draf dapat diubah.');
                $owned->update($values);
                DB::table('diagnostic_test_questions')->where('diagnostic_test_id', $id)->delete();
            }
            foreach ($data['soal'] as $item) {
                DB::table('diagnostic_test_questions')->insert(['diagnostic_test_id' => $id, 'question_id' => $item['soal_id'], 'position' => $item['urutan']]);
            }

            return response()->json(['data' => ['id' => $id]], $create ? 201 : 200);
        });
    }

    public function testStatus(Request $request, int $id)
    {
        $data = $request->validate(['status' => 'required|in:aktif,selesai']);

        return DB::transaction(function () use ($request, $id, $data) {
            $owned = $this->owned('diagnostic_tests', $request)->where('id', $id);
            $test = $owned->lockForUpdate()->firstOrFail();
            if ($data['status'] === 'aktif') {
                abort_unless($test->status === 'draft', 409);
                $questions = DB::table('diagnostic_test_questions as t')->join('questions as q', 'q.id', '=', 't.question_id')
                    ->where('t.diagnostic_test_id', $id)->get(['q.aspect_code', 'q.review_status']);
                abort_if($questions->pluck('aspect_code')->unique()->count() !== 4 || $questions->contains(fn ($q) => $q->review_status !== 'approved'), 422, 'Tes membutuhkan soal disetujui untuk keempat aspek.');
                $owned->update(['status' => 'active', 'activated_at' => now()]);
            } else {
                abort_unless($test->status === 'active', 409);
                $owned->update(['status' => 'finished', 'finished_at' => now()]);
            }

            return ['success' => true];
        });
    }
}
