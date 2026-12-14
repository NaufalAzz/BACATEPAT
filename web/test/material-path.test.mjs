import test from 'node:test';
import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import {journeyConnector,journeyMark,materialCardDescription,materialLibrary,materialPathProgress,materialProgressMarkup,materialProgressPercent,nextMaterialInPath,readingCompletionEligible} from '../src/material-library.js';

const rows=Array.from({length:8},(_,index)=>({id:index+1,aspect_code:index<4?'huruf':'kata',level:1,completed_at:null}));

test('progress uses the entire authorized path and preserves fractions',()=>{
  assert.deepEqual(materialPathProgress(rows),{completed:0,total:8,ratio:0});
  rows[0].completed_at='2026-12-13';
  assert.deepEqual(materialPathProgress(rows),{completed:1,total:8,ratio:.125});
  for(let i=1;i<4;i++)rows[i].completed_at='2026-12-13';
  assert.deepEqual(materialPathProgress(rows),{completed:4,total:8,ratio:.5});
  assert.deepEqual(materialPathProgress(rows,'huruf'),{completed:4,total:4,ratio:1});
  for(let i=4;i<8;i++)rows[i].completed_at='2026-12-13';
  assert.deepEqual(materialPathProgress(rows),{completed:8,total:8,ratio:1});
  assert.deepEqual(materialPathProgress([]),{completed:0,total:0,ratio:0});
});

test('next material skips completed items and respects category',()=>{
  const path=rows.map(m=>({...m,completed_at:null}));
  path[0].completed_at='2026-12-13';path[1].completed_at='2026-12-13';
  assert.equal(nextMaterialInPath(path,1)?.id,3);
  assert.equal(nextMaterialInPath(path,8,'huruf')?.id,3);
  for(const m of path)m.completed_at='2026-12-13';
  assert.equal(nextMaterialInPath(path,1),null);
});

test('opening a reader alone never completes it',()=>{
  assert.equal(readingCompletionEligible(false,true,30000),false);
  assert.equal(readingCompletionEligible(true,false,30000),false);
  assert.equal(readingCompletionEligible(true,true,11999),false);
  assert.equal(readingCompletionEligible(true,true,12000),true);
});

test('progress geometry survives style-src self CSP at every boundary',()=>{
  for(const completed of [0,1,2,4,6,8]){
    const markup=materialProgressMarkup({completed,total:8},1);
    const track=Number(markup.match(/library-progress-track[^>]*width="([\d.]+)"/)?.[1]);
    const fill=Number(markup.match(/library-progress-fill[^>]*width="([\d.]+)"/)?.[1]);
    assert.equal(fill/track,completed/8);
    assert.equal(materialProgressPercent({completed,total:8}),new Intl.NumberFormat('id-ID',{maximumFractionDigits:1}).format(completed/8*100));
    assert.doesNotMatch(markup,/\sstyle=/);
  }
  const css=readFileSync(new URL('../src/material-reader.css',import.meta.url),'utf8');
  assert.match(css,/\.library-progress-track\{fill:var\(--line\)\}/);
  assert.match(css,/\.library-progress-fill\{fill:var\(--accent\)\}/);
  assert.match(css,/\.library-hub \.library-search\{grid-template-columns:minmax\(0,1fr\) 112px/);
});

test('journey lines represent only contiguous completed materials',()=>{
  const path=[{completed_at:'2026-12-13'},{completed_at:null},{completed_at:'2026-12-13'},{completed_at:'2026-12-13'}];
  assert.equal((journeyConnector(path,0).match(/<path/g)||[]).length,1);
  assert.doesNotMatch(journeyConnector(path,0),/class="is-complete"/);
  assert.doesNotMatch(journeyConnector(path,2),/class="is-complete" d="M27 0/);
  assert.match(journeyConnector(path,2),/class="is-complete" d="M27 50/);
  assert.match(journeyConnector(path,3),/class="is-complete" d="M27 0/);
  assert.doesNotMatch(journeyConnector(path,3),/M27 50/);
  assert.doesNotMatch(journeyConnector(path,2),/style=|tabindex=/);
});

test('category marks stay decorative and the journey progress has an accessible label',()=>{
  assert.match(journeyMark('huruf'),/journey-illustration/);
  assert.match(journeyMark('huruf'),/glyph-small/);
  assert.match(journeyMark('suku_kata'),/journey-illustration/);
  assert.match(journeyMark('suku_kata'),/class="join"/);
  assert.match(journeyMark('kata',{title:'Membaca kata buku'}),/library-word-art/);
  assert.match(journeyMark('kata',{title:'Membaca kata lain'}),/word-book/);
  assert.match(journeyMark('kalimat'),/sentence-word/);
  assert.match(materialProgressMarkup({completed:1,total:8},'semua','Perjalanan belajar selesai'),/aria-label="Perjalanan belajar selesai"/);
});

test('material descriptions retain complete words and rely on visual line clamping',()=>{
  const description='Baca huruf dengan jelas sampai akhir kalimat';
  assert.equal(materialCardDescription({description}),description);
  assert.equal(materialCardDescription({content:'Baca kata.\nLalu sebutkan bunyinya.'}),'Baca kata. Lalu sebutkan bunyinya.');
  assert.equal(materialCardDescription({description:'   ',content:'Lihat huruf A.'}),'Lihat huruf A.');
  const css=readFileSync(new URL('../src/material-reader.css',import.meta.url),'utf8');
  assert.match(css,/\.library-hub \.library-node-copy>small\{[^}]*-webkit-line-clamp:2/);
});

test('student route renders the same authorized materials in Jalur and Daftar without locks',async()=>{
  const originalDocument=globalThis.document,originalStorage=globalThis.localStorage;
  const items=[
    {id:21,title:'Huruf A',aspect_code:'huruf',level:1,completed_at:'2026-12-13'},
    {id:22,title:'Kata buku',aspect_code:'kata',level:1,completed_at:null},
  ];
  const views=['path','list'].map(view=>({dataset:{view},onclick:null}));
  let html='';const values=new Map();
  globalThis.localStorage={getItem:key=>values.get(key)||null,setItem:(key,value)=>values.set(key,value)};
  globalThis.document={querySelector:selector=>selector==='.library-search'?{}:null,querySelectorAll:selector=>selector==='[data-view]'?views:[]};
  try{
    await materialLibrary({user:{role:'siswa',id:7},route:'/siswa/materi',epoch:()=>1,isCurrent:()=>true,
      data:{materials:items,practice:[]},api:{get:async path=>path==='siswa/adaptif'?{data:null}:{data:items,path:items,total:2,last_page:1}}},value=>{html=value;});
    assert.match(html,/1 dari 2 materi dipelajari/);
    assert.match(html,/library-journey-connector/);
    assert.match(html,/href="#\/siswa\/materi\/21"/);
    assert.match(html,/href="#\/siswa\/materi\/22"/);
    assert.match(html,/class="library-material-action is-next-material" href="#\/siswa\/materi\/22"/);
    assert.doesNotMatch(html,/class="[^"]*is-locked|data-locked/);
    views[1].onclick();
    await new Promise(resolve=>setImmediate(resolve));
    assert.match(html,/class="library-catalog"/);
    assert.doesNotMatch(html,/library-journey-connector/);
    assert.match(html,/href="#\/siswa\/materi\/21"/);
    assert.match(html,/href="#\/siswa\/materi\/22"/);
  }finally{globalThis.document=originalDocument;globalThis.localStorage=originalStorage;}
});
