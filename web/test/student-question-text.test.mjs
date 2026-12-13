import test from 'node:test';
import assert from 'node:assert/strict';
import {studentStimulus} from '../src/student-question-text.js';
import {exerciseGuidance,exercisePage} from '../src/student.js';

test('listening stimuli hide transcribed answers without removing useful non-audio text',()=>{
  for(const letter of ['b','m','i','s','p'])assert.equal(studentStimulus({tipe:'multiple_choice',stimulus:`Bunyi yang terdengar: /${letter}/.`}),'Dengarkan bunyinya, lalu pilih huruf yang sesuai.');
  assert.equal(studentStimulus({tipe:'audio_comprehension',stimulus:'Ibu membaca buku.'}),'Dengarkan rekaman, lalu pilih jawaban yang sesuai.');
  assert.equal(studentStimulus({tipe:'multiple_choice',stimulus:'Lihat gambar apel.'}),'Lihat gambar apel.');
});

test('all eight question types have neutral, type-appropriate guidance',()=>{
  const types=['multiple_choice','short_answer','essay','oral_reading','audio_comprehension','word_arrangement','matching','true_false'];
  for(const tipe of types){const text=exerciseGuidance({tipe,aspek:'huruf',stimulus:'Dengarkan bunyinya, lalu pilih huruf yang sesuai.'},false);assert.ok(text.length>20);assert.doesNotMatch(text,/\/b\/|jawabannya/i);}
  assert.equal(exerciseGuidance({tipe:'multiple_choice'},true),'Dengarkan bunyinya, lalu pilih huruf yang sesuai.');
});

test('the real exercise route never renders a raw phoneme transcript',async()=>{
  const previous={document:globalThis.document,fetch:globalThis.fetch,sessionStorage:globalThis.sessionStorage};
  const app={innerHTML:'',firstElementChild:{isConnected:true},querySelector:()=>null,querySelectorAll:()=>[]};
  const answer={disabled:false,isConnected:true};
  globalThis.document={querySelector:selector=>selector==='.exercise-answer'?{insertAdjacentHTML(){},matches:()=>false,querySelector:()=>null,querySelectorAll:()=>[]}:selector==='[data-action=answer]'?answer:null,querySelectorAll:()=>[]};
  globalThis.fetch=async()=>({ok:true,json:async()=>({})});
  globalThis.sessionStorage={getItem:()=>'{"id":42,"kind":"latihan"}'};
  const snapshot={soal:[{soal_id:9,tipe:'multiple_choice',aspek:'huruf',pertanyaan:'Pilih huruf yang sesuai.',stimulus:'Bunyi yang terdengar: /b/.',opsi:['b','m'],penilaian:{},terkirim:true}]};
  const ctx={route:'/siswa/kerjakan',epoch:()=>1,isCurrent:()=>true,api:{get:async route=>({data:route.endsWith('/soal')?snapshot:{status:'ready'}})},audio:{stop(){},addEventListener(){},removeEventListener(){}},mic:{state:'idle',cancel(){},addEventListener(){}}};
  try{await exercisePage(app,ctx);assert.match(app.innerHTML,/Dengarkan bunyinya, lalu pilih huruf yang sesuai/);assert.doesNotMatch(app.innerHTML,/Bunyi yang terdengar|\/b\//);}
  finally{for(const [key,value] of Object.entries(previous))value===undefined?delete globalThis[key]:globalThis[key]=value;}
});
