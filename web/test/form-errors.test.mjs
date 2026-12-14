import test from 'node:test';
import assert from 'node:assert/strict';
import {Api,ApiError} from '../src/api.js';
import {errorHTML,attachmentError} from '../src/ui.js';
import {validateQuestionDraft} from '../src/question-bank.js';

const draft={tipe:'pilihan_ganda',pertanyaan:'Pilih huruf yang tepat',skor_maksimal:'100',opsi:'A\nB',kunci_jawaban:'A'};
test('question form rejects blank text, bad scores and mismatched answer keys',()=>{
  assert.match(validateQuestionDraft({...draft,pertanyaan:'   '}),/pertanyaan/);
  assert.match(validateQuestionDraft({...draft,skor_maksimal:'abc'}),/Skor/);
  assert.match(validateQuestionDraft({...draft,kunci_jawaban:'C'}),/kunci/);
  assert.match(validateQuestionDraft({...draft,opsi:'A\na'}),/sama/);
  assert.equal(validateQuestionDraft(draft),null);
});
test('type-dependent question fields are validated before request',()=>{
  assert.match(validateQuestionDraft({...draft,tipe:'baca_lisan',teks_target:'  '}),/target/);
  assert.match(validateQuestionDraft({...draft,tipe:'esai',rubrik:' ',contoh_jawaban:'Contoh'}),/rubrik/);
  assert.match(validateQuestionDraft({...draft,tipe:'susun_kata',jawaban:'satu'}),/susunan/);
  assert.match(validateQuestionDraft({...draft,tipe:'menjodohkan',pasangan:'a|b\nc'}),/pasangan/);
  assert.match(validateQuestionDraft({...draft,tipe:'pemahaman_audio'}),/audio/);
  assert.equal(validateQuestionDraft({...draft,tipe:'pemahaman_audio'},{audioId:'verified-id'}),null);
});
test('attachments reject empty, oversized and mismatched files before upload',()=>{
  assert.match(attachmentError({name:'cover.png',size:0,type:'image/png'},'image'),/kosong/);
  assert.match(attachmentError({name:'cover.png',size:21*1024*1024,type:'image/png'},'image'),/20 MB/);
  assert.match(attachmentError({name:'voice.txt',size:120,type:'text/plain'},'audio'),/Jenis/);
  assert.equal(attachmentError({name:'voice.mp3',size:120,type:'audio/mpeg'},'audio'),null);
});
test('API errors are actionable without exposing server internals',async()=>{
  const old=globalThis.fetch;
  try{
    globalThis.fetch=async()=>new Response(JSON.stringify({message:'SQLSTATE[HY000] secret'}),{status:500});
    await assert.rejects(new Api('/api/v1',null).post('guru/kelas',{}),e=>e instanceof ApiError&&e.status===500&&!e.message.includes('SQLSTATE'));
    globalThis.fetch=async()=>new Response('<html>upstream error</html>',{status:503});
    await assert.rejects(new Api('/api/v1',null).get('guru/kelas'),e=>e.status===503&&!e.message.includes('html'));
    globalThis.fetch=async()=>new Response(JSON.stringify({message:'The judul field is required.',errors:{judul:['The judul field is required.']}}),{status:422});
    await assert.rejects(new Api('/api/v1',null).post('guru/materi',{}),e=>e.status===422&&errorHTML(e).includes('Judul: Wajib diisi.')&&!errorHTML(e).includes('The judul'));
  }finally{globalThis.fetch=old;}
});
