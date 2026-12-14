import test from 'node:test';
import assert from 'node:assert/strict';
import {studentPage} from '../src/student.js';

test('student dashboard and practice reuse the four existing aspect illustrations',async()=>{
  const codes=['huruf','suku_kata','kata','kalimat'];
  const materials=codes.map((aspect_code,index)=>({id:index+1,title:`Materi ${index+1}`,aspect_code,level:1,content:'Bacaan'}));
  const data={materials,recommendations:[],practice:[],questions:[]};
  let html='';
  await studentPage({route:'/siswa/beranda',data,user:{nama:'Anak Belajar',kelas:'1A'},epoch:()=>1,isCurrent:()=>true,api:{get:async path=>({data:path.includes('adaptif')?null:[]})}},value=>{html=value;});
  assert.match(html,/class="list-item aspect-visual" data-aspect="huruf"/);
  assert.match(html,/<svg class="journey-illustration"/);
  assert.match(html,/<div class="dashboard-quick-actions">/);
  assert.match(html,/<a class="btn wide" href="#\/siswa\/diagnostik"><svg[^>]+>/);
  assert.match(html,/<a class="text-btn" href="#\/siswa\/evaluasi"><svg[^>]+>/);
  const originalDocument=globalThis.document;
  globalThis.document={querySelectorAll:()=>[]};
  try{
    await studentPage({route:'/siswa/latihan',data,user:{nama:'Anak Belajar'}},value=>{html=value;});
    for(const code of codes)assert.match(html,new RegExp(`class="practice-group aspect-visual" data-aspect="${code}"`));
    assert.equal((html.match(/<svg class="journey-illustration"/g)||[]).length,4);
  }finally{globalThis.document=originalDocument;}
});
