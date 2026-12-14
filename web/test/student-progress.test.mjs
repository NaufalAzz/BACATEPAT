import test from 'node:test';
import assert from 'node:assert/strict';
import {progressRecords,progressScore,progressPositions,progressPeriod,progressPlot,progressLabelIndices,progressPointLabel,studyDays,studentProgressHTML,journalScoreMarkup} from '../src/student-progress.js';

test('progress preserves measured zero, rejects missing and invalid percentages, and sorts actual timestamps',()=>{
  const response={aspek:{huruf:[{id:3,skor:'72.00',tanggal:'2026-12-08 10:00:00'},{id:1,skor:0,tanggal:'2026-12-01 09:00:00'},{id:2,skor:null,tanggal:'2026-12-02'}],kata:[{id:4,skor:100,tanggal:'2026-12-05'},{id:5,skor:70,tanggal:'invalid'}],kalimat:[{skor:101,tanggal:'2026-12-08'}]}};
  const rows=progressRecords(response);
  assert.deepEqual(rows.map(x=>[x.aspect,x.score]),[['huruf',0],['kata',100],['huruf',72]]);
  assert.deepEqual(response.aspek.huruf.map(x=>x.id),[3,1,2]);
  for(const value of [null,undefined,'',' ',true,[],{},NaN,Infinity,-1,101])assert.equal(progressScore(value),null);
  assert.equal(progressScore('0.00'),0);
});

test('attempt order separates close timestamps on a fixed 0–100 percentage scale',()=>{
  const rows=progressRecords({aspek:{kata:[{skor:0,tanggal:'2026-12-01'},{skor:50,tanggal:'2026-12-02'},{skor:75,tanggal:'2026-12-05'}]}});
  assert.deepEqual(progressPositions(rows).map(p=>[p.x,p.y]),[[4,100],[50,50],[96,25]]);
  const html=progressPlot(rows,'kata');
  assert.match(html,/100%/);assert.match(html,/0%/);assert.match(html,/aria-label="Percobaan ke-1 · Nilai 0%/);
  assert.match(html,/<td>75%<\/td>/);
  assert.match(html,/>Ke-1<\/text>/);
  assert.match(html,/Urutan latihan/);
  assert.match(html,/Total: 3 percobaan latihan/);
  assert.doesNotMatch(html,/<small>\d+ Des<\/small>/);
});

test('attempt labels adapt to plot width without dropping points or repeated dates',()=>{
  assert.deepEqual(progressLabelIndices(4,500),[0,1,2,3]);
  assert.deepEqual(progressLabelIndices(24,260),[0,6,12,17,23]);
  assert.equal(progressLabelIndices(24,1000).length,19);
  const same=new Date('2026-12-08T17:19:00');
  const rows=Array.from({length:24},(_,i)=>({score:i%2?100:0,date:same,id:i,aspect:'huruf'}));
  const html=progressPlot(rows,'huruf');
  assert.equal((html.match(/data-progress-point=/g)||[]).length,24);
  assert.equal((html.match(/<tr><td>/g)||[]).length,24);
  assert.match(html,/Total: 24 percobaan latihan/);
  assert.equal(progressPointLabel(4,rows[3]),'Percobaan ke-4 · Nilai 100% · 8 Desember 2026, 17.19');
});

test('single result uses a compact score ring; simultaneous attempts remain separate',()=>{
  const rows=progressRecords({aspek:{huruf:[{skor:0,tanggal:'2026-12-08'}]}});
  assert.equal(progressPositions(rows)[0].x,50);
  assert.doesNotMatch(progressPlot(rows,'huruf'),/<polyline/);
  assert.match(progressPlot(rows,'huruf'),/sp-single/);
  assert.match(progressPlot(rows,'huruf'),/stroke-dasharray="0 100"/);
  assert.match(progressPlot([...rows,{...rows[0],score:50}],'huruf'),/<polyline/);
  assert.deepEqual(progressPositions([...rows,{...rows[0],score:50}]).map(p=>p.x),[4,96]);
  assert.match(progressPlot([],'huruf'),/Belum ada hasil Huruf/);
});

test('empty aspect charts reuse the learning illustrations without inventing scores',()=>{
  for(const code of ['huruf','suku_kata','kata','kalimat']){
    const html=progressPlot([],code);
    assert.match(html,new RegExp(`class="sp-chart-empty aspect-visual" data-aspect="${code}"`));
    assert.match(html,/<svg class="journey-illustration"/);
    assert.doesNotMatch(html,/sp-ring-fill|sp-point|Nilai 0%/);
  }
});

test('period boundaries retain valid zero and long histories cap plot without hiding detail',()=>{
  const now=new Date('2026-12-13T12:00:00');
  const rows=progressRecords({aspek:{huruf:[{skor:0,tanggal:'2026-12-07 09:00:00'},{skor:95,tanggal:'2026-12-08 09:00:00'},{skor:100,tanggal:'2026-11-01 09:00:00'}]}});
  assert.deepEqual(progressPeriod(rows,'7',now).map(p=>p.score),[0,95]);
  assert.equal(progressPeriod(rows,'30',now).length,2);
  assert.equal(progressPeriod(rows,'all',now).length,3);
  const long=Array.from({length:40},(_,i)=>({...rows[0],score:i%2?100:0,date:new Date(2026,11,i+1)}));
  const html=progressPlot(long,'huruf');
  assert.equal((html.match(/data-progress-point=/g)||[]).length,24);
  assert.equal((html.match(/<tr><td>/g)||[]).length,40);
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

test('journal score bar preserves zero and pending states without CSP-blocked inline styles',()=>{
  for(const [score,width,label] of [[0,0,'0%'],[12.5,12.5,'12.5%'],[100,100,'100%'],[null,0,'—']]){
    const html=journalScoreMarkup(score);
    assert.match(html,new RegExp(`class="journal-score-track-fill" width="${width}"`));
    assert.ok(html.includes(`<b>${label}</b>`));
    assert.doesNotMatch(html,/style="/);
  }
  assert.match(journalScoreMarkup('not-a-score'),/<b>—<\/b>/);
});

test('pending recordings are announced without becoming zero-score observations',()=>{
  const html=studentProgressHTML({data:{practice:[],recordings:[{status:'uploaded'}]}},{aspek:{}});
  assert.match(html,/1 rekaman menunggu penilaian guru/);
  assert.match(html,/Belum ada hasil Huruf/);
  assert.doesNotMatch(html,/Percobaan ke-1 · Nilai 0%/);
});
