import test from 'node:test';
import assert from 'node:assert/strict';
import {adaptiveStudentHTML,adaptiveTeacherHTML,adaptiveMistakeHTML} from '../src/adaptive-learning.js';

const data={focus:'huruf',evidence_note:'Hasil belum cukup.',aspects:{
  huruf:{status:'data_belum_cukup',sufficient:false,evidence_count:1,pending:false},
  kata:{status:'perlu_latihan',sufficient:true,evidence_count:3,guidance_score:0,pending:false},
},recommendation:{material_id:42,title:'Huruf A',reason:'Yuk, berlatih.',source:'system',practice_available:true}};

test('student guidance preserves zero scores and only links to the authorized recommendation supplied by API',()=>{
  const html=adaptiveStudentHTML(data);
  assert.match(html,/0%/);
  assert.match(html,/Perlu hasil lain/);
  assert.match(html,/#\/siswa\/materi\/42/);
  assert.match(html,/#\/siswa\/materi\/42\?latihan=1/);
  assert.doesNotMatch(html,/jawaban|kunci/i);
});

test('teacher guidance identifies a teacher selection and escapes all external text',()=>{
  const html=adaptiveTeacherHTML({...data,recommendation:{...data.recommendation,source:'teacher',title:'<script>alert(1)</script>'}});
  assert.match(html,/Pilihan Guru/);
  assert.doesNotMatch(html,/<script>/);
  assert.match(html,/Data belum cukup/);
});

test('no published material never fabricates a recommendation',()=>{
  const html=adaptiveStudentHTML({...data,recommendation:null});
  assert.doesNotMatch(html,/#\/siswa\/materi\//);
  assert.match(html,/Belum ada materi/);
});

test('mistake review links only authorized API suggestions and never renders answers',()=>{
  const html=adaptiveMistakeHTML({mistake_review:{pending:false,items:[
    {aspect:'huruf',skill:'huruf_awal',label:'Huruf awal kata',count:2,material_id:42,practice_available:true},
    {aspect:'kata',label:'<img src=x onerror=alert(1)>',count:1,material_id:null,practice_available:false},
  ]}});
  assert.match(html,/Ayo Belajar Lagi/);
  assert.match(html,/#\/siswa\/materi\/42\?latihan=1/);
  assert.doesNotMatch(html,/<img/);
  assert.doesNotMatch(html,/kunci|jawaban benar/i);
  assert.equal((html.match(/#\/siswa\/materi\//g)||[]).length,2);
});

test('empty and pending review are distinct without inventing mistakes',()=>{
  assert.match(adaptiveMistakeHTML({mistake_review:{pending:true,items:[]}}),/Penilaian masih ditunggu/);
  assert.match(adaptiveMistakeHTML({mistake_review:{pending:false,items:[]}}),/Belum ada jawaban/);
  assert.equal(adaptiveMistakeHTML(null),'');
});
