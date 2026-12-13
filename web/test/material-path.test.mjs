import test from 'node:test';
import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import {materialPathProgress,materialProgressMarkup,materialProgressPercent,nextMaterialInPath,readingCompletionEligible} from '../src/material-library.js';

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
