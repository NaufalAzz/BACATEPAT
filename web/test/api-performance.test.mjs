import test from 'node:test';
import assert from 'node:assert/strict';
import {Api} from '../src/api.js';

const json=(value,status=200)=>new Response(JSON.stringify(value),{status,headers:{'Content-Type':'application/json'}});

test('identical GETs share one in-flight request and return independent data',async()=>{
  const original=globalThis.fetch;let calls=0,release;
  globalThis.fetch=(url,options)=>{calls++;return new Promise((resolve,reject)=>{
    release=resolve;options.signal.addEventListener('abort',()=>reject(new DOMException('aborted','AbortError')),{once:true});
  });};
  try{
    const api=new Api('/api/v1',null),first=api.get('siswa/adaptif'),second=api.get('siswa/adaptif');
    assert.equal(calls,1);release(json({data:{focus:'huruf'}}));
    const [a,b]=await Promise.all([first,second]);a.data.focus='kata';
    assert.equal(b.data.focus,'huruf');
  }finally{globalThis.fetch=original;}
});

test('only the short-lived learning-data read is cached and mutations invalidate it',async()=>{
  const original=globalThis.fetch;let calls=0;
  globalThis.fetch=async()=>{calls++;return json({data:{revision:calls}});};
  try{
    const api=new Api('/api/v1',null);
    const first=await api.get('auth/learning-data');
    const cached=await api.get('auth/learning-data');
    assert.equal(calls,1);assert.equal(cached.data.revision,first.data.revision);
    await api.post('siswa/materi/1/selesai',{});
    const refreshed=await api.get('auth/learning-data');
    assert.equal(calls,3);assert.equal(refreshed.data.revision,3);
    api.setToken('different-user');await api.get('auth/learning-data');
    assert.equal(calls,4);
  }finally{globalThis.fetch=original;}
});

test('aborting stale navigation cancels the shared network request',async()=>{
  const original=globalThis.fetch;let aborted=false;
  globalThis.fetch=(_url,options)=>new Promise((_resolve,reject)=>{
    options.signal.addEventListener('abort',()=>{aborted=true;reject(new DOMException('aborted','AbortError'));},{once:true});
  });
  try{
    const api=new Api('/api/v1',null),navigation=new AbortController();
    const request=api.get('siswa/materi',{signal:navigation.signal});
    navigation.abort();
    await assert.rejects(request,/dibatalkan/);
    assert.equal(aborted,true);
  }finally{globalThis.fetch=original;}
});

test('a pre-mutation read cannot repopulate the invalidated cache',async()=>{
  const original=globalThis.fetch;let calls=0,release;
  globalThis.fetch=(url,options)=>{calls++;return new Promise((resolve,reject)=>{
    if(calls===1){release=resolve;options.signal.addEventListener('abort',()=>reject(new DOMException('aborted','AbortError')),{once:true});}
    else resolve(json({data:{revision:calls}}));
  });};
  try{
    const api=new Api('/api/v1',null),oldRead=api.get('auth/learning-data');
    await api.post('material-completions',{});
    release(json({data:{revision:1}}));await oldRead;
    const latest=await api.get('auth/learning-data');
    assert.equal(calls,3);assert.equal(latest.data.revision,3);
  }finally{globalThis.fetch=original;}
});
