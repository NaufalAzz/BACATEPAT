import test from 'node:test';
import assert from 'node:assert/strict';
import {studentProgressChart,teacherReportChart} from '../src/teacher.js';
import {progressPlot,progressPointLabel} from '../src/student-progress.js';

test('teacher chart separates same-time records by actual order and keeps zero',()=>{
  const at='2026-12-08T17:19:00';
  const rows=[
    {id:3,recorded_at:at,aspect_code:'huruf',score:100},
    {id:1,recorded_at:at,aspect_code:'huruf',score:0},
    {id:2,recorded_at:at,aspect_code:'huruf',score:50},
  ];
  const html=studentProgressChart(rows,'huruf');
  assert.match(html,/cx="34" cy="216"/);
  assert.match(html,/cx="380" cy="125"/);
  assert.match(html,/cx="726" cy="34"/);
  assert.match(html,/Catatan ke-1: Huruf, 0%/);
  assert.match(html,/Urutan catatan \(3\)/);
  assert.equal((html.match(/class="aspect-huruf t-chart-point"/g)||[]).length,3);
  assert.equal(studentProgressChart([{...rows[0],score:null}],'huruf'),'');
});

test('student chart exposes real aspect and time without rendering a fabricated pending score',()=>{
  const date=new Date('2026-12-08T17:19:00');
  const points=[{id:1,date,score:0,aspect:'huruf'},{id:2,date,score:95,aspect:'huruf'}];
  const html=progressPlot(points,'huruf');
  assert.match(html,/aria-pressed="false" data-progress-point="0"/);
  assert.match(html,/Percobaan ke-1 · Nilai 0% · 8 Desember 2026, 17.19 · Huruf/);
  assert.match(progressPointLabel(2,points[1],true),/Nilai 95%.*Huruf/);
  assert.equal(progressPlot([],'huruf').includes('Nilai 0%'),false);
});

test('teacher report chart excludes missing grades and orders real observations',()=>{
  const html=teacherReportChart([{a:'kata',rows:[
    {id:3,tanggal:'2026-12-09',skor:100},
    {id:1,tanggal:'2026-12-07',skor:null},
    {id:2,tanggal:'2026-12-08',skor:0},
  ]}]);
  assert.match(html,/2 pengamatan berskor/);
  assert.match(html,/cx="30" cy="170"/);
  assert.match(html,/cx="540" cy="40"/);
  assert.match(html,/Kata: 0%/);
  assert.doesNotMatch(html,/3 pengamatan/);
  assert.equal(teacherReportChart([{a:'huruf',rows:[{tanggal:'2026-12-07',skor:null}]}]),'');
  const mixed=teacherReportChart([
    {a:'huruf',rows:[{tanggal:'2026-12-07',skor:0}]},
    {a:'kata',rows:[{tanggal:'2026-12-08',skor:100}]},
  ]);
  assert.doesNotMatch(mixed,/<polyline class="line /);
  assert.match(mixed,/Garis hanya menghubungkan aspek yang sama/);
});
