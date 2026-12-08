import test from 'node:test';
import assert from 'node:assert/strict';
import {progressRecords,progressScore,progressPositions,progressPlot,studyDays,studentProgressHTML} from '../src/student-progress.js';

test('progress preserves measured zero, rejects missing and invalid percentages, and sorts actual timestamps',()=>{
  const response={aspek:{huruf:[{id:3,skor:'72.00',tanggal:'2026-12-08 10:00:00'},{id:1,skor:0,tanggal:'2026-12-01 09:00:00'},{id:2,skor:null,tanggal:'2026-12-02'}],kata:[{id:4,skor:100,tanggal:'2026-12-05'},{id:5,skor:70,tanggal:'invalid'}],kalimat:[{skor:101,tanggal:'2026-12-08'}]}};
  const rows=progressRecords(response);
  assert.deepEqual(rows.map(x=>[x.aspect,x.score]),[['huruf',0],['kata',100],['huruf',72]]);
  assert.deepEqual(response.aspek.huruf.map(x=>x.id),[3,1,2]);
  for(const value of [null,undefined,'',' ',true,[],{},NaN,Infinity,-1,101])assert.equal(progressScore(value),null);
  assert.equal(progressScore('0.00'),0);
});

test('timeline uses elapsed time and a fixed percentage scale, not equal spacing or observed maxima',()=>{
  const rows=progressRecords({aspek:{kata:[{skor:0,tanggal:'2026-12-01'},{skor:50,tanggal:'2026-12-02'},{skor:75,tanggal:'2026-12-05'}]}});
  assert.deepEqual(progressPositions(rows).map(p=>[p.x,p.y]),[[4,100],[27,50],[96,25]]);
  const html=progressPlot(rows,'kata');
  assert.match(html,/100%/);assert.match(html,/0%/);assert.match(html,/data-score="0"/);
  assert.match(html,/<td>75%<\/td>/);
});

test('single and simultaneous observations do not invent a trend; missing observations have an empty state',()=>{
  const rows=progressRecords({aspek:{huruf:[{skor:0,tanggal:'2026-12-08'}]}});
  assert.equal(progressPositions(rows)[0].x,50);
  assert.doesNotMatch(progressPlot(rows,'huruf'),/<polyline/);
  assert.match(progressPlot(rows,'huruf'),/Baru satu hasil/);
  assert.doesNotMatch(progressPlot([...rows,{...rows[0],score:50}],'huruf'),/<polyline/);
  assert.match(progressPlot([],'huruf'),/Belum ada hasil Huruf/);
});

test('study durations use seven actual calendar days and distinguish zero-duration sessions from no sessions',()=>{
  const now=new Date('2026-12-08T12:00:00');
  const days=studyDays([
    {started_at:'2026-12-08 09:00:00',finished_at:'2026-12-08 09:00:00'},
    {started_at:'2026-12-07 10:00:00',finished_at:'2026-12-07 10:02:00'},
    {started_at:'2026-12-01 10:00:00',finished_at:'2026-12-01 10:30:00'},
    {started_at:'2026-12-08 11:00:00',finished_at:null},
    {started_at:'2026-12-08 14:00:00',finished_at:'2026-12-08 14:10:00'},
  ],now);
  assert.equal(days.length,7);assert.equal(days.at(-1).sessions,1);assert.equal(days.at(-1).minutes,0);
  assert.equal(days.at(-2).minutes,2);assert.equal(days[0].sessions,0);
});

test('all four aspects remain available and missing latest data is not shown as a zero score',()=>{
  const html=studentProgressHTML({data:{practice:[]}},{aspek:{kalimat:[{skor:0,tanggal:'2026-12-08'}]}});
  assert.equal((html.match(/data-progress-select=/g)||[]).length,4);
  assert.match(html,/data-selected-aspect="kalimat"/);
  assert.match(html,/<strong>0%<\/strong>/);assert.match(html,/<strong>—<\/strong>/);
  assert.match(html,/7 HARI TERAKHIR/);assert.doesNotMatch(html,/4 minggu/);
});

test('chart positions and score widths remain compatible with the existing restrictive CSP',()=>{
  const html=studentProgressHTML({data:{practice:[]}},{aspek:{huruf:[{skor:0,tanggal:'2026-12-01'},{skor:72,tanggal:'2026-12-08'}]}});
  assert.doesNotMatch(html,/style="/);
  assert.match(html,/<circle class="sp-point" cx="4%" cy="100%"/);
  assert.match(html,/<rect width="72" height="6"/);
  assert.match(html,/<rect width="0" height="6"/);
});
