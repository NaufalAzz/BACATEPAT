import test from 'node:test';
import assert from 'node:assert/strict';
import {teacherPage} from '../src/teacher.js';

const emptyData=()=>({classes:[],students:[],mastery:[],gaps:[],recommendations:[],practice:[],diagnostics:[],evaluations:[],recordings:[],materials:[]});
const deferred=()=>{let resolve;const promise=new Promise(done=>{resolve=done;});return {promise,resolve};};

test('student detail ignores a response after navigation before markup or handlers are initialized',async()=>{
  const original=globalThis.document;
  const lookups=[];
  globalThis.document={querySelector(selector){lookups.push(selector);return null;},querySelectorAll(){return [];}};
  try{
    const response=deferred();let current=true,rendered=false,requests=0;
    const ctx={route:'/guru/siswa/900201',data:emptyData(),epoch:()=>4,isCurrent:()=>current,api:{get(){requests++;return response.promise;}}};
    const page=teacherPage(ctx,()=>{rendered=true;});
    current=false;
    response.resolve({data:{id:900201,nama:'Siswa QA',status:'aktif'}});
    await page;
    assert.equal(rendered,false);
    assert.equal(requests,1);
    assert.deepEqual(lookups,[]);
  }finally{globalThis.document=original;}
});

test('student detail ignores history responses that arrive after the route becomes stale',async()=>{
  const original=globalThis.document;
  const lookups=[];
  globalThis.document={querySelector(selector){lookups.push(selector);return null;},querySelectorAll(){return [];}};
  try{
    const pending=[deferred(),deferred(),deferred(),deferred()],queue=[...pending];let current=true,rendered=false,requests=0;
    const ctx={route:'/guru/siswa/900201',data:emptyData(),epoch:()=>4,isCurrent:()=>current,api:{get(path){requests++;return path.endsWith('/900201')?Promise.resolve({data:{id:900201,nama:'Siswa QA',status:'aktif'}}):queue.shift().promise;}}};
    const page=teacherPage(ctx,()=>{rendered=true;});
    for(let i=0;i<10&&requests<5;i++)await new Promise(resolve=>setImmediate(resolve));
    assert.equal(requests,5);
    current=false;
    for(const result of pending)result.resolve({data:[]});
    await page;
    assert.equal(requests,5);
    assert.equal(rendered,false);
    assert.deepEqual(lookups,[]);
  }finally{globalThis.document=original;}
});
