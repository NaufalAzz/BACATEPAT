import test from 'node:test';
import assert from 'node:assert/strict';
import {questionForPreview,lockSavedDraftFields,studioHistoryHTML,studioUsageHTML,studioMaterialPreviewHTML} from '../src/studio.js';
import {questionPreviewHTML} from '../src/question-preview.js';

const types=['pilihan_ganda','jawaban_singkat','esai','baca_lisan','pemahaman_audio','susun_kata','menjodohkan','benar_salah'];
test('Studio Kreasi reuses the real student preview for all eight question types',()=>{
  for(const tipe of types){
    const item={tipe,pertanyaan:'Baca <teks> ini',opsi_jawaban:['A','B'],teks_target:'apel',penilaian:{jawaban:['Ini apel'],pasangan:[{kiri:'apel',kanan:'buah'},{kiri:'buku',kanan:'bacaan'}]}};
    const preview=questionForPreview(item),html=questionPreviewHTML(preview);
    assert.match(html,/<div class="question-student-preview exercise"/);
    assert.match(html,/Baca &lt;teks&gt; ini/);
    assert.doesNotMatch(html,/Baca <teks> ini/);
    assert.ok(preview.question_type);
  }
});
test('Audio comprehension preview never invents an audio URL',()=>{
  const preview=questionForPreview({tipe:'pemahaman_audio',pertanyaan:'Dengarkan bunyi.',opsi_jawaban:['A','B']});
  assert.equal(preview.assessment.audio_id,undefined);
  assert.doesNotMatch(questionPreviewHTML(preview),/<audio/);
});
test('Saved drafts remain reviewable but cannot be edited or reuploaded in Studio',()=>{
  const field=selector=>({selector,disabled:false,readOnly:false,matches(query){return selector==='select'||selector==='input[type="file"]' ? query.includes(selector) : false;}});
  const controls=[field('textarea'),field('input'),field('select'),field('input[type="file"]')];
  const article={dataset:{},querySelectorAll:()=>controls};
  lockSavedDraftFields(article,false);
  assert.equal(controls.some(control=>control.disabled||control.readOnly),false);
  lockSavedDraftFields(article,true);
  assert.equal(article.dataset.saved,'true');
  assert.equal(controls[0].readOnly,true);
  assert.equal(controls[1].readOnly,true);
  assert.equal(controls[2].disabled,true);
  assert.equal(controls[3].disabled,true);
});
test('Studio history keeps older requests reachable and distinguishes saved from pending',()=>{
  const first={data:[{id:1,kind:'materi',status:'succeeded',result_ids:'[]',created_at:'2026-12-14T10:00:00Z'}],current_page:1,last_page:2};
  const next={data:[{id:2,kind:'soal',status:'succeeded',result_ids:'[42]',created_at:'2026-12-14T11:00:00Z'}],current_page:2,last_page:2};
  assert.match(studioHistoryHTML(first),/Siap ditinjau/);
  assert.match(studioHistoryHTML(first),/data-history-more/);
  const html=studioHistoryHTML(next,first.data);
  assert.match(html,/#1/);
  assert.match(html,/#2/);
  assert.match(html,/Tersimpan/);
  assert.doesNotMatch(html,/data-history-more/);
});
test('Studio displays only provider-reported token counts, including after preview reload',()=>{
  const html=studioUsageHTML({input_tokens:354,output_tokens:853,total_tokens:1207});
  assert.match(html,/Masuk 354/);
  assert.match(html,/Keluar 853/);
  assert.match(html,/Total 1\.207/);
  assert.match(studioUsageHTML({input_tokens:354,output_tokens:853}),/Total —/);
  assert.match(studioUsageHTML(null),/belum tersedia/);
  assert.doesNotMatch(studioUsageHTML(null),/1207|1\.207/);
});
test('Generated material uses the existing student material renderer for each learning stage',()=>{
  const item={judul:'Mengenal Huruf A',deskripsi:'Belajar bentuk A dan a.',tujuan:'Mengenali huruf A.',blok:[
    {jenis:'text',keterangan:'Pahami Dulu',teks:'Huruf A besar ditulis A.'},
    {jenis:'text',keterangan:'Lihat Contoh',teks:'A pada kata api.'},
    {jenis:'text',keterangan:'Coba Sendiri',teks:'Tunjuk huruf A.'},
    {jenis:'text',keterangan:'Rangkuman',teks:'Huruf A dibaca a.'},
  ]};
  const html=studioMaterialPreviewHTML(item,'huruf',1);
  for(const stage of item.blok)assert.match(html,new RegExp(stage.keterangan));
  assert.match(html,/Mengenal Huruf A/);
  assert.match(html,/library-block/);
});
