import test from 'node:test';
import assert from 'node:assert/strict';
import {finishExercise} from '../src/exercise-result.js';
import {exercisePage} from '../src/student.js';

function setup(score,status='completed'){
  const values=new Map([['bacatepat.attempt','{"id":42,"kind":"latihan"}']]);
  const storage={getItem:key=>values.get(key)??null,setItem:(key,value)=>values.set(key,value),removeItem:key=>values.delete(key)};
  const calls=[],cues=[],classes=[],app={innerHTML:'',querySelector:selector=>selector==='.exercise-complete'?{classList:{add:name=>classes.push(name)}}:null};
  const ctx={api:{post:async route=>{calls.push(route);return {data:{status,skor:score}};}},mic:{cancel:()=>calls.push('mic.cancel')},data:{materials:[{id:5,status:'active'}]}};
  const effects={stop:()=>cues.push('stop'),event:cue=>cues.push(cue)};
  return {app,ctx,storage,effects,calls,cues,classes};
}

test('the actual completion handler renders the API zero score without legacy success',async()=>{
  for(const score of [0,'0']){
    const fixture=setup(score);
    await finishExercise(fixture.app,fixture.ctx,{ref:{id:42,kind:'latihan',materialId:5},snapshot:{soal:[{soal_id:1}]},graded:new Map([[1,false]]),storage:fixture.storage,effects:fixture.effects});
    assert.equal(fixture.calls[0],'siswa/latihan/42/selesai');
    assert.match(fixture.app.innerHTML,/result-needs/);
    assert.match(fixture.app.innerHTML,/0<small>%<\/small>/);
    assert.match(fixture.app.innerHTML,/Ulangi latihan/);
    assert.doesNotMatch(fixture.app.innerHTML,/result-excellent|Terima kasih sudah belajar|Kamu membaca dengan sangat baik/);
    assert.deepEqual(fixture.cues,['stop','notification']);
    assert.equal(fixture.storage.getItem('bacatepat.attempt'),null);
  }
});

test('completion boundaries and pending use only the appropriate result state',async()=>{
  for(const [score,status,expected] of [[59,'completed','needs'],[60,'completed','moderate'],[79,'completed','moderate'],[80,'completed','excellent'],[100,'completed','excellent'],[null,'waiting_teacher','pending'],[null,'completed','unavailable']]){
    const fixture=setup(score,status);
    await finishExercise(fixture.app,fixture.ctx,{ref:{id:42,kind:'latihan',materialId:5},snapshot:{soal:[{soal_id:1,tipe:'multiple_choice'}]},graded:new Map(),storage:fixture.storage,effects:fixture.effects});
    assert.match(fixture.app.innerHTML,new RegExp(`result-${expected}`));
    if(expected==='pending'||expected==='unavailable')assert.doesNotMatch(fixture.app.innerHTML,/0<small>%<\/small>/);
    if(expected!=='excellent')assert.doesNotMatch(fixture.cues.join(','),/exercise/);
    assert.deepEqual(fixture.classes,expected==='unavailable'?[]:['motion-new-result']);
  }
});

test('a finalized result is celebrated only once for the same attempt',async()=>{
  const fixture=setup(100),args={ref:{id:42,kind:'latihan',materialId:5},snapshot:{soal:[]},graded:new Map(),storage:fixture.storage,effects:fixture.effects};
  await finishExercise(fixture.app,fixture.ctx,args);
  await finishExercise(fixture.app,fixture.ctx,args);
  assert.deepEqual(fixture.classes,['motion-new-result']);
  assert.equal(fixture.cues.filter(cue=>cue==='exercise').length,1);
});

test('completion feedback is tracked per attempt and never precedes server confirmation',async()=>{
  const fixture=setup(80),args={ref:{id:42,kind:'latihan',materialId:5},snapshot:{soal:[]},graded:new Map(),storage:fixture.storage,effects:fixture.effects};
  await finishExercise(fixture.app,fixture.ctx,args);
  await finishExercise(fixture.app,fixture.ctx,{...args,ref:{...args.ref,id:43}});
  await finishExercise(fixture.app,fixture.ctx,args);
  assert.equal(fixture.cues.filter(cue=>cue==='exercise').length,2);
  assert.equal(fixture.storage.getItem('bacatepat.result-feedback:latihan:42'),'shown');
  const failed=setup(100);
  failed.ctx.api.post=async()=>{throw Error('Jaringan terputus.');};
  await assert.rejects(finishExercise(failed.app,failed.ctx,{...args,storage:failed.storage,effects:failed.effects}),/Jaringan terputus/);
  assert.deepEqual(failed.cues,[]);
  assert.deepEqual(failed.classes,[]);
  assert.equal(failed.storage.getItem('bacatepat.result-feedback:latihan:42'),null);
});

test('the /siswa/kerjakan route completes a submitted exercise with the adaptive result',async()=>{
  const previous={document:globalThis.document,fetch:globalThis.fetch,sessionStorage:globalThis.sessionStorage};
  const fixture=setup(0),question={soal_id:9,tipe:'multiple_choice',pertanyaan:'Pilih huruf A',opsi:['A','B'],terkirim:true};
  const answer={disabled:false,isConnected:true,onclick:null,textContent:'Lanjutkan →',classList:{add(){},remove(){}}};
  const answerPanel={insertAdjacentHTML(){},matches:()=>false,querySelector:()=>null,querySelectorAll:()=>[]};
  globalThis.document={querySelector:selector=>selector==='.exercise-answer'?answerPanel:selector==='[data-action=answer]'?answer:null,querySelectorAll:()=>[]};
  globalThis.sessionStorage=fixture.storage;
  globalThis.fetch=async()=>({ok:true,json:async()=>({})});
  const app={innerHTML:'',firstElementChild:{isConnected:true},querySelector:()=>null,querySelectorAll:()=>[]};
  const routes=[];
  const ctx={...fixture.ctx,route:'/siswa/kerjakan',epoch:()=>1,isCurrent:()=>true,navigate:route=>routes.push(route),audio:{stop(){},addEventListener(){},removeEventListener(){}},mic:{state:'idle',cancel(){},addEventListener(){}}};
  ctx.api.get=async route=>({data:route==='siswa/latihan/hasil/42/soal'?{soal:[question]}:{}});
  try{
    await exercisePage(app,ctx);
    assert.match(app.innerHTML,/aria-label="Jawaban tersimpan"[^>]*aria-valuenow="1"/);
    assert.match(app.innerHTML,/1 jawaban tersimpan/);
    assert.equal(typeof answer.onclick,'function');
    await answer.onclick({target:answer});
    assert.deepEqual(routes,[]);
    assert.match(app.innerHTML,/result-needs/);
    assert.match(app.innerHTML,/0<small>%<\/small>/);
    assert.doesNotMatch(app.innerHTML,/Terima kasih sudah belajar|result-excellent/);
    assert.ok(fixture.calls.includes('siswa/latihan/42/selesai'));
  }finally{
    for(const [key,value] of Object.entries(previous))value===undefined?delete globalThis[key]:globalThis[key]=value;
  }
});
