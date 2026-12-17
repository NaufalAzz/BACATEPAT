<?php

namespace App\Http\Controllers;

use App\Services\MaterialLibrary;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Storage;
use Illuminate\Support\Str;

class MaterialLibraryController
{
    private function path(int $student)
    {
        return app(MaterialLibrary::class)->accessible($student)
            ->leftJoin('material_completions as completion', function ($join) use ($student) {
                $join->on('completion.material_id', '=', 'materials.id')->where('completion.student_id', $student);
            })
            ->select('materials.id', 'materials.aspect_code', 'materials.level', 'materials.title', 'materials.estimated_minutes', 'completion.completed_at')
            ->orderBy('materials.level')
            ->orderByRaw("CASE materials.aspect_code WHEN 'huruf' THEN 1 WHEN 'suku_kata' THEN 2 WHEN 'kata' THEN 3 WHEN 'kalimat' THEN 4 ELSE 5 END")
            ->orderByRaw('CASE WHEN materials.estimated_minutes IS NULL THEN 1 ELSE 0 END')
            ->orderBy('materials.estimated_minutes')->orderBy('materials.title')->orderBy('materials.id')->get();
    }

    private function student(Request $r): int
    {
        return DB::table('students')->where('user_id',$r->user()->id)->where('status','aktif')->firstOrFail()->id;
    }

    public function index(Request $r)
    {
        $data=$r->validate(['q'=>'sometimes|string|max:150','aspek'=>'sometimes|exists:learning_aspects,code']);
        $student = $this->student($r);
        $page = app(MaterialLibrary::class)->accessible($student)
            // List cards only need their summary metadata. In particular, omit
            // structured lesson blocks until the student opens a lesson.
            ->select(['materials.id', 'materials.title', 'materials.description', 'materials.content',
                'materials.aspect_code', 'materials.level', 'materials.estimated_minutes', 'materials.status'])
            ->selectSub(DB::table('material_completions')
                ->select('completed_at')
                ->whereColumn('material_id', 'materials.id')
                ->where('student_id', $student)
                ->limit(1), 'completed_at')
            ->when($data['q']??null,fn($q,$text)=>$q->where('title','like','%'.$text.'%'))
            ->when($data['aspek']??null,fn($q,$aspect)=>$q->where('aspect_code',$aspect))
            ->orderBy('materials.level')
            ->orderByRaw("CASE materials.aspect_code WHEN 'huruf' THEN 1 WHEN 'suku_kata' THEN 2 WHEN 'kata' THEN 3 WHEN 'kalimat' THEN 4 ELSE 5 END")
            ->orderByRaw('CASE WHEN materials.estimated_minutes IS NULL THEN 1 ELSE 0 END')
            ->orderBy('materials.estimated_minutes')->orderBy('materials.title')->orderBy('materials.id')->paginate(30);
        return response()->json(array_merge($page->toArray(), ['path' => $this->path($student)]));
    }

    public function show(Request $r, int $id)
    {
        $student=$this->student($r);
        $material=app(MaterialLibrary::class)->accessible($student)->where('id',$id)->firstOrFail();
        $material->completed_at=DB::table('material_completions')->where('material_id',$id)->where('student_id',$student)->value('completed_at');
        $studentRow=DB::table('students')->find($student);
        $teacher=DB::table('classes')->where('id',$studentRow->current_class_id)->value('teacher_id');
        $material->practice_available=DB::table('questions')->where('material_id',$id)->where('teacher_id',$teacher)
            ->where('aspect_code',$material->aspect_code)->where('level',$material->level)
            ->where('review_status','approved')->whereIn('usage_scope',['practice','both'])
            ->when(! $studentRow->parent_consent,fn($q)=>$q->where('question_type','!=','oral_reading'))->exists();
        return ['data'=>$material, 'path'=>$this->path($student)];
    }

    public function complete(Request $r, int $id)
    {
        $student=$this->student($r);
        app(MaterialLibrary::class)->accessible($student)->where('id',$id)->firstOrFail();
        $created=DB::table('material_completions')->insertOrIgnore(['material_id'=>$id,'student_id'=>$student,'completed_at'=>now()])===1;
        return ['success'=>true,'newly_completed'=>$created,'completed_at'=>DB::table('material_completions')->where('material_id',$id)->where('student_id',$student)->value('completed_at')];
    }

    public function upload(Request $r)
    {
        $r->validate(['file'=>'required|file|max:20480|extensions:jpg,jpeg,png,webp,mp3,m4a,wav,pdf|mimetypes:image/jpeg,image/png,image/webp,audio/mpeg,audio/mp4,audio/wav,audio/x-wav,application/pdf']);
        $file=$r->file('file'); $path=$file->store('learning-attachments','local');
        abort_unless($path,503,'Lampiran belum dapat disimpan.');
        try {
            $id=(string) Str::uuid();
            DB::table('learning_attachments')->insert(['id'=>$id,'teacher_id'=>$r->user()->id,'path'=>$path,
                'name'=>mb_substr(basename($file->getClientOriginalName()),0,255),'mime'=>$file->getMimeType(),'size'=>$file->getSize()]);
            return response()->json(['data'=>['id'=>$id]],201);
        } catch (\Throwable $e) { Storage::disk('local')->delete($path); throw $e; }
    }

    public function attachment(Request $r, string $asset)
    {
        $row=DB::table('learning_attachments')->where('id',$asset)->firstOrFail();
        if ($r->user()->role==='guru') abort_unless($row->teacher_id===$r->user()->id,404);
        else {
            $student=$this->student($r);
            $materials=app(MaterialLibrary::class)->accessible($student)->get();
            $allowed=$materials->contains(function ($m) use ($asset) {
                return $m->cover_attachment_id===$asset || collect(json_decode($m->content_blocks??'[]',true))->contains('lampiran_id',$asset);
            });
            foreach (['practice','diagnostic'] as $kind) {
                if ($allowed) break;
                $allowed=DB::table($kind.'_attempt_answers as a')->join($kind.'_attempts as t','t.id','=','a.'.$kind.'_attempt_id')
                    ->where('t.student_id',$student)->where(function($q)use($asset){$q->where('assessment_snapshot->audio_id',$asset)->orWhere('assessment_snapshot->gambar_id',$asset);})->exists();
            }
            abort_unless($allowed,404);
        }
        abort_unless(Storage::disk('local')->exists($row->path),404);
        return response()->file(Storage::disk('local')->path($row->path),['Content-Type'=>$row->mime,
            'Cache-Control'=>'private, no-store','X-Content-Type-Options'=>'nosniff','Content-Security-Policy'=>"default-src 'none'; sandbox"])->setPrivate();
    }
}
