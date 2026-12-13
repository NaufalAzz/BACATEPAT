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

const tokens=readFileSync(new URL('../src/theme-tokens.css',import.meta.url),'utf8');
function darkTokens(teacher){
 const values={};
 for(const rule of tokens.matchAll(/([^{}]+)\{([^{}]*)\}/g)){
  const selector=rule[1].trim();
  if(selector!==':root[data-theme="dark"]'&&!(teacher&&selector===':root[data-theme="dark"][data-role="teacher"]'))continue;
  for(const [,key,value] of rule[2].matchAll(/(--[\w-]+):\s*([^;]+);?/g))values[key]=value.trim();
 }
 return values;
}
function contrast(a,b){
 const luminance=hex=>{const channels=hex.slice(1).match(/../g).map(v=>parseInt(v,16)/255).map(v=>v<=.04045?v/12.92:((v+.055)/1.055)**2.4);return channels[0]*.2126+channels[1]*.7152+channels[2]*.0722;};
 const x=luminance(a),y=luminance(b);return (Math.max(x,y)+.05)/(Math.min(x,y)+.05);
}
test('dark role illustrations, action ink and field boundaries remain distinguishable',()=>{
 for(const teacher of [false,true]){
  const t=darkTokens(teacher);
  for(const surface of ['--surface-card','--surface-raised','--surface-field']){
   assert.ok(contrast(t['--theme-text'],t[surface])>=4.5,surface);
   assert.ok(contrast(t['--control-outline'],t[surface])>=3,surface+' control boundary');
  }
  for(const fill of ['--illustration-primary','--illustration-secondary'])assert.ok(contrast(t['--illustration-ink'],t[fill])>=4.5,fill);
  assert.notEqual(t['--illustration-primary'],t['--illustration-secondary']);
  assert.ok(contrast(t['--action-fill'],t['--action-ink'])>=4.5);
 }
});

test('soft dark surfaces and role actions remain distinct',()=>{
 const student=darkTokens(false),teacher=darkTokens(true);
 assert.equal(student['--surface-shell'],'#19232e');
 assert.equal(student['--surface-card'],'#202c37');
 assert.equal(student['--surface-raised'],'#283642');
 assert.equal(teacher['--surface-shell'],'#192536');
 assert.equal(teacher['--surface-card'],'#202c3b');
 assert.equal(teacher['--surface-raised'],'#2a3a4d');
 assert.equal(student['--theme-accent'],'#a4c7b2');
 assert.equal(teacher['--theme-accent'],'#adc8e1');
 assert.ok(contrast(student['--action-fill'],student['--action-ink'])>=4.5);
 assert.ok(contrast(teacher['--action-fill'],teacher['--action-ink'])>=4.5);
 for(const t of [student,teacher]){
  assert.ok(contrast(t['--action-hover-fill'],t['--action-ink'])>=4.5);
  assert.ok(contrast(t['--action-pressed-fill'],t['--action-ink'])>=4.5);
  assert.ok(contrast(t['--interactive-accent'],t['--interactive-hover'])>=4.5);
 }
});

test('dark featured panels keep readable copy and primary actions',()=>{
 const css=readFileSync(new URL('../src/styles.css',import.meta.url),'utf8');
 for(const teacher of [false,true]){
  const t=darkTokens(teacher);
  assert.ok(contrast(t['--feature-heading'],t['--feature-surface'])>=4.5);
  assert.ok(contrast(t['--feature-copy'],t['--feature-surface'])>=4.5);
  assert.ok(contrast(t['--feature-gold'],t['--feature-surface'])>=4.5);
  assert.ok(contrast(t['--feature-action-ink'],t['--feature-action'])>=4.5);
 }
 for(const panel of ['.hero','.journal-hero','.voice-reading-hero','.voice-entry-banner','.exercise-audio-main','.t-info-card','.t-rec']){
  assert.ok(css.includes(panel),panel);
 }
 assert.match(css,/:root\[data-theme="dark"\] \.hero \.btn\{background:var\(--feature-action\)/);
});
