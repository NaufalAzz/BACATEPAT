import test from 'node:test';
import assert from 'node:assert/strict';
import {resultState,resultCounts,exerciseResultHTML,resultSound,retryExercise} from '../src/exercise-result.js';

test('result thresholds use the actual score, including zero',()=>{
  for(const [score,expected] of [[0,'needs'],[30,'needs'],[59,'needs'],[60,'moderate'],[79,'moderate'],[80,'excellent'],[100,'excellent']]){const result={status:'completed',skor:score};assert.equal(resultState(result),expected);assert.match(exerciseResultHTML({result}),new RegExp(`result-${expected}`));}
  assert.equal(resultState({status:'waiting_teacher',skor:null}),'pending');
  assert.equal(resultState({status:'completed',skor:null}),'unavailable');
  assert.equal(resultState({status:'completed',skor:{huruf:80}}),'unavailable');
  assert.match(exerciseResultHTML({result:{status:'completed',skor:79.5}}),/79,5<small>%/);
});

test('low and pending states never receive a success illustration or sound',()=>{
  const low=exerciseResultHTML({result:{status:'completed',skor:0},questions:[]});
  assert.match(low,/result-needs/);assert.match(low,/Yuk, baca lagi/);assert.doesNotMatch(low,/Kamu membaca dengan sangat baik|<span>✓<\/span>/);
  assert.equal(resultSound(resultState({skor:0})), 'notification');
  assert.equal(resultSound(resultState({skor:100})), 'exercise');
  const pending=exerciseResultHTML({result:{status:'waiting_teacher',skor:null},questions:[{tipe:'oral_reading'}]});
  assert.match(pending,/result-pending/);assert.match(pending,/Lihat status penilaian/);assert.match(pending,/1 bacaan atau jawaban menunggu/);assert.doesNotMatch(pending,/0<small>%/);
});

test('answer counts appear only when complete and known',()=>{
  const questions=[{soal_id:1},{soal_id:2}];
  assert.deepEqual(resultCounts({skor:60},questions,new Map([[1,true],[2,false]])),{correct:1,incorrect:1});
  assert.equal(resultCounts({skor:60},questions,new Map([[1,true]])),null);
  assert.equal(resultCounts({status:'waiting_teacher',skor:null,correct_count:1},questions,new Map([[1,true],[2,false]])),null);
  assert.deepEqual(resultCounts({skor:100,correct_count:2},questions),{correct:2,incorrect:0});
});

test('retry is offered only when eligible; material and diagnostic fallbacks remain usable',()=>{
  const result={status:'completed',skor:30},material={id:14,status:'active'};
  const eligible=exerciseResultHTML({result,questions:[],material,canRetry:true});
  assert.match(eligible,/data-action="result-retry"/);assert.match(eligible,/#\/siswa\/materi\/14/);
  const unavailable=exerciseResultHTML({result,questions:[],canRetry:false,kind:'diagnostik'});
  assert.doesNotMatch(unavailable,/data-action="result-retry"/);assert.match(unavailable,/#\/siswa\/materi/);
  const moderate=exerciseResultHTML({result:{status:'completed',skor:79},canRetry:true,material});
  assert.match(moderate,/Coba lagi/);assert.match(moderate,/Lihat kemajuan belajar/);
});

test('diagnostic per-aspect results are shown without inventing an overall score',()=>{
  const html=exerciseResultHTML({result:{status:'completed',skor:{huruf:85,kata:0}},kind:'diagnostik'});
  assert.match(html,/Nilai per aspek/);assert.match(html,/Huruf<\/span><b>85%/);assert.match(html,/Kata<\/span><b>0%/);assert.match(html,/Nilai belum tersedia/);
});

test('retry uses the existing start endpoint and rejects unavailable material',async()=>{
  const calls=[],api={post:async(...args)=>{calls.push(args);return {data:{hasil_id:81}};}};
  assert.deepEqual(await retryExercise(api,{id:14,status:'active'}),{id:81,kind:'latihan',readingOnly:false,materialId:14});
  assert.deepEqual(calls[0],['siswa/latihan/mulai',{materi_id:14}]);
  await assert.rejects(retryExercise(api,{id:14,status:'inactive'}),/belum dapat diulang/);
  assert.equal(calls.length,1);
});
