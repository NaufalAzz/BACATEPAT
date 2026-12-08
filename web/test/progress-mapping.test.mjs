import test from 'node:test';
import assert from 'node:assert/strict';
import {teacherPage} from '../src/teacher.js';

test('progress page maps full aspect codes and preserves measured zero separately from missing',async()=>{
  const prior=globalThis.document;
  const submit={onclick:null};
  globalThis.document={querySelector:selector=>selector==='[data-action=pdf]'?submit:null};
  try{
    let html='';
    const ctx={
      route:'/guru/perkembangan?siswa=41',
      user:{nama:'Guru QA'},
      data:{students:[{id:41,name:'Siswa QA'}],classes:[]},
      api:{get:async()=>({data:{aspek:{huruf:[{skor:0,tanggal:'2026-12-01',aspect_code:'huruf'}],kata:[{skor:72,tanggal:'2026-12-02',aspect_code:'kata'}]}}})},
    };
    await teacherPage(ctx,value=>{html=value;});
    assert.match(html,/0%/);
    assert.match(html,/72%/);
    assert.match(html,/—/);
    assert.ok(html.includes('cx="30" cy="170"'));
    assert.ok(html.includes('cx="540" cy="76.4"'));
  }finally{globalThis.document=prior;}
});
