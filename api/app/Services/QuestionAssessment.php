<?php

namespace App\Services;

use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\Rule;

class QuestionAssessment
{
    public const TYPES = ['pilihan_ganda'=>'multiple_choice','baca_lisan'=>'oral_reading','jawaban_singkat'=>'short_answer',
        'esai'=>'essay','pemahaman_audio'=>'audio_comprehension','susun_kata'=>'word_arrangement','menjodohkan'=>'matching','benar_salah'=>'true_false'];

    public function validate(Request $r): array
    {
        $data=$r->validate([
            'aspek'=>'required|exists:learning_aspects,code','tingkat_kesulitan'=>'required|integer|between:1,3',
            'tipe'=>['required',Rule::in(array_keys(self::TYPES))], 'penggunaan'=>'required|in:diagnostik,latihan,keduanya',
            'pertanyaan'=>'required|string|max:10000','stimulus'=>'nullable|string|max:10000',
            'petunjuk'=>'nullable|string|max:4000','umpan_balik'=>'nullable|string|max:4000',
            'materi_id'=>['nullable','integer',Rule::exists('materials','id')->where('teacher_id',$r->user()->id)],
            'opsi_jawaban'=>'sometimes|array|min:2|max:10','opsi_jawaban.*'=>'required|string|max:500|distinct',
            'kunci_jawaban'=>'nullable|string|max:500','teks_target'=>'nullable|string|max:500',
            'penilaian'=>'sometimes|array:skor_maksimal,contoh_jawaban,rubrik,jawaban,pasangan,audio_id,gambar_id', 'penilaian.skor_maksimal'=>'sometimes|numeric|between:1,1000',
            'penilaian.contoh_jawaban'=>'nullable|string|max:10000','penilaian.rubrik'=>'nullable|string|max:10000',
            'penilaian.jawaban'=>'sometimes|array|min:1|max:30','penilaian.jawaban.*'=>'required|string|max:500|distinct',
            'penilaian.pasangan'=>'sometimes|array|min:2|max:10','penilaian.pasangan.*.kiri'=>'required|string|max:200|distinct',
            'penilaian.pasangan.*.kanan'=>'required|string|max:200|distinct',
            'penilaian.audio_id'=>'nullable|uuid','penilaian.gambar_id'=>'nullable|uuid',
        ]);
        $type=self::TYPES[$data['tipe']];$a=$data['penilaian']??[];
        $a['skor_maksimal']=(float)($a['skor_maksimal']??100);
        if(in_array($type,['multiple_choice','audio_comprehension','true_false'],true)) {
            if($type==='true_false')$data['opsi_jawaban']=['Benar','Salah'];
            abort_unless(count($data['opsi_jawaban']??[])>=2&&in_array($data['kunci_jawaban']??null,$data['opsi_jawaban'],true),422,'Pilih kunci dari opsi jawaban.');
        }
        if($type==='oral_reading')abort_unless(trim($data['teks_target']??'')!=='',422,'Teks target bacaan wajib diisi.');
        if($type==='essay')abort_unless(trim($a['rubrik']??'')!==''&&trim($a['contoh_jawaban']??'')!=='',422,'Esai membutuhkan contoh jawaban dan rubrik.');
        if(in_array($type,['short_answer','word_arrangement'],true))abort_unless(count($a['jawaban']??[])>0,422,'Isi jawaban yang diterima.');
        if($type==='word_arrangement')abort_unless(count($a['jawaban'])===1&&count(preg_split('/\s+/u',trim($a['jawaban'][0])))>=2,422,'Isi satu susunan kata yang benar.');
        if($type==='matching')abort_unless(count($a['pasangan']??[])>=2,422,'Isi sedikitnya dua pasangan.');
        if($type==='audio_comprehension')abort_unless(!empty($a['audio_id']),422,'Unggah audio untuk soal pemahaman.');
        foreach(['audio_id'=>'audio/','gambar_id'=>'image/'] as $field=>$mime)if(!empty($a[$field]))abort_unless(DB::table('learning_attachments')->where('id',$a[$field])->where('teacher_id',$r->user()->id)->where('mime','like',$mime.'%')->exists(),422,'Lampiran soal tidak sesuai atau tidak dapat diakses.');
        $data['penilaian']=$a;return $data;
    }

    public function save(Request $r, ?int $id): int
    {
        $data=$this->validate($r);
        return DB::transaction(function()use($r,$id,$data){
            if($id){DB::table('questions')->where('id',$id)->where('teacher_id',$r->user()->id)->lockForUpdate()->firstOrFail();
                foreach(['diagnostic_test_questions','diagnostic_attempt_answers','practice_attempt_answers','assignment_questions'] as $table)if(DB::table($table)->where('question_id',$id)->exists()){$id=null;break;}}
            $type=self::TYPES[$data['tipe']];
            $values=['teacher_id'=>$r->user()->id,'material_id'=>$data['materi_id']??null,'aspect_code'=>$data['aspek'],'level'=>$data['tingkat_kesulitan'],
                'question_type'=>$type,'usage_scope'=>['diagnostik'=>'diagnostic','latihan'=>'practice','keduanya'=>'both'][$data['penggunaan']],
                'prompt'=>$data['pertanyaan'],'stimulus_text'=>$data['stimulus']??null,'hint'=>$data['petunjuk']??null,'explanation'=>$data['umpan_balik']??null,
                'target_text'=>$type==='oral_reading'?$data['teks_target']:null,'assessment'=>json_encode($data['penilaian'],JSON_UNESCAPED_UNICODE),
                'review_status'=>'draft','reviewed_at'=>null,'reviewed_by_teacher_id'=>null];
            if($id){DB::table('questions')->where('id',$id)->update($values);DB::table('question_options')->where('question_id',$id)->delete();}
            else $id=DB::table('questions')->insertGetId($values);
            if(in_array($type,['multiple_choice','true_false','audio_comprehension'],true))foreach($data['opsi_jawaban'] as $i=>$text)DB::table('question_options')->insert(['question_id'=>$id,'position'=>$i+1,'option_text'=>$text,'is_correct'=>$text===$data['kunci_jawaban']]);
            app(LearningNarration::class)->sync('question',$id);return $id;
        });
    }

    public static function score(string $type, array $rules, mixed $response, ?string $correct = null): ?float
    {
        if(in_array($type,['essay','oral_reading'],true))return null;
        $normal=fn($text)=>mb_strtolower(preg_replace('/\s+/u',' ',trim((string)$text)));
        if(in_array($type,['multiple_choice','true_false','audio_comprehension'],true))return $response===$correct?100:0;
        if($type==='matching') {
            if(!is_array($response))return 0;
            $pairs=$rules['pasangan']??[];$matched=0;
            foreach($pairs as $p)if(($response[$p['kiri']]??null)===$p['kanan'])$matched++;
            return count($pairs)?round(100*$matched/count($pairs),2):0;
        }
        if($type==='word_arrangement'&&is_array($response))$response=implode(' ',$response);
        foreach($rules['jawaban']??[] as $answer)if($normal($response)===$normal($answer))return 100;
        return 0;
    }

    public static function publicRules(array $rules, string $type): array
    {
        $public=array_intersect_key($rules,array_flip(['audio_id','gambar_id','skor_maksimal']));
        if($type==='word_arrangement'){$words=preg_split('/\s+/u',trim($rules['jawaban'][0]??''));sort($words,SORT_STRING);$public['kata']=$words;}
        if($type==='matching'){$public['kiri']=array_column($rules['pasangan']??[],'kiri');$right=array_column($rules['pasangan']??[],'kanan');sort($right,SORT_STRING);$public['kanan']=$right;}
        return $public;
    }
}
