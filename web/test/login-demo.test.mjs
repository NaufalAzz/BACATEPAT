import test from 'node:test';
import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import {mountDemoLogin} from '../src/demo-ui.js';

function fixture(role, api) {
  const button={disabled:true,textContent:'',listeners:{},addEventListener(type,listener){this.listeners[type]=listener;}};
  const status={textContent:'',innerHTML:''};
  const section={
    isConnected:false,
    attributes:new Map(),
    set innerHTML(markup){this.markup=markup;},
    querySelector(selector){return selector==='[data-demo-role]'?button:selector==='.demo-login-status'?status:null;},
    setAttribute(name,value){this.attributes.set(name,value);},
    removeAttribute(name){this.attributes.delete(name);}
  };
  const card={append(child){assert.equal(child,section);section.isConnected=true;}};
  const previous=globalThis.document;
  globalThis.document={createElement:()=>section};
  const logins=[];
  try{mountDemoLogin(card,role,api,data=>logins.push(data));}
  finally{globalThis.document=previous;}
  return {button,status,section,logins};
}

test('login card includes only its own role and retains the existing demo endpoint',async()=>{
  for(const role of ['siswa','guru']){
    const calls=[];
    let finish;
    const api={get:async path=>{assert.equal(path,'auth/demo/availability');return {data:{available:true}};},
      post:(path,data)=>{calls.push([path,data]);return new Promise(resolve=>{finish=resolve;});}};
    const view=fixture(role,api);
    assert.match(view.section.markup,new RegExp(`data-demo-role="${role}"`));
    assert.doesNotMatch(view.section.markup,new RegExp(`data-demo-role="${role==='guru'?'siswa':'guru'}"`));
    assert.match(view.section.markup,/demo-login-divider/);
    await Promise.resolve();
    assert.equal(view.button.disabled,false);
    const first=view.button.listeners.click();
    await view.button.listeners.click();
    assert.deepEqual(calls,[['auth/demo/start',{role}]]);
    assert.equal(view.button.disabled,true);
    assert.equal(view.section.attributes.get('aria-busy'),'true');
    finish({data:{token:'local-test-token',user:{role}}});
    await first;
    assert.equal(view.logins.length,1);
    assert.equal(view.logins[0].user.role,role);
  }
});

test('unavailable or failed demo stays safe and returns a clear retry state',async()=>{
  const unavailable=fixture('siswa',{get:async()=>({data:{available:false}}),post:()=>{throw Error('unexpected request');}});
  await Promise.resolve();
  assert.equal(unavailable.button.disabled,true);
  assert.match(unavailable.status.textContent,/belum diaktifkan/);

  const retry=fixture('guru',{get:async()=>({data:{available:true}}),post:async()=>{throw Error('Koneksi terputus');}});
  await Promise.resolve();
  await retry.button.listeners.click();
  assert.equal(retry.button.disabled,false);
  assert.match(retry.status.innerHTML,/Koneksi terputus/);
  assert.equal(retry.section.attributes.has('aria-busy'),false);
  assert.equal(retry.logins.length,0);
});

test('login route places the demo control inside the same card as the form',()=>{
  const app=readFileSync(new URL('../src/app.js',import.meta.url),'utf8');
  const css=readFileSync(new URL('../src/demo.css',import.meta.url),'utf8');
  assert.match(app,/mountDemoLogin\(app\.querySelector\('\.login-card'\),role,api/);
  assert.match(app,/Login Guru.*Login Siswa/);
  assert.match(app,/Masuk ke ruang guru.*Masuk sebagai siswa/);
  assert.doesNotMatch(css,/\.demo-access|\.demo-role/);
});
