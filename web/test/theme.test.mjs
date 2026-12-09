import assert from 'node:assert/strict';
import test from 'node:test';
import vm from 'node:vm';
import {readFileSync} from 'node:fs';
const init=readFileSync(new URL('../src/theme-init.js',import.meta.url),'utf8');
test('theme bootstrap sets saved preference before rendering, preserving default light',()=>{
 for(const [saved,mode] of [[null,'light'],['dark','dark'],['light','light'],['invalid','light']]){
  const document={documentElement:{dataset:{}}};
  vm.runInNewContext(init,{document,localStorage:{getItem:()=>saved},location:{hash:'#/guru/ringkasan'}});
  assert.equal(document.documentElement.dataset.theme,mode);
  assert.equal(document.documentElement.dataset.role,'teacher');
 }
});
test('blocked local storage still boots a readable light student theme',()=>{
 const document={documentElement:{dataset:{}}};
 vm.runInNewContext(init,{document,localStorage:{getItem(){throw Error('unavailable');}},location:{hash:'#/siswa/kerjakan'}});
 assert.equal(document.documentElement.dataset.theme,'light');
 assert.equal(document.documentElement.dataset.role,'student');
});
