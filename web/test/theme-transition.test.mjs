import test from 'node:test';
import assert from 'node:assert/strict';
import {installThemeControl} from '../src/theme.js';

function classes() {
  const values = new Set();
  return {
    add: name => values.add(name),
    remove: name => values.delete(name),
    contains: name => values.has(name),
    toggle: (name, enabled) => enabled ? values.add(name) : values.delete(name),
  };
}

test('theme transition starts only on a user toggle and reverses cleanly', () => {
  const globals = Object.fromEntries(['document','window','getComputedStyle','localStorage','MutationObserver','requestAnimationFrame','setTimeout','clearTimeout','location'].map(key=>[key,globalThis[key]]));
  const root = {dataset:{theme:'light'},classList:classes(),offsetWidth:44};
  const button = {dataset:{},classList:classes(),attributes:{},setAttribute(name,value){this.attributes[name]=value;},getAttribute(name){return this.attributes[name];}};
  const host = {querySelector:()=>null,insertBefore(node){node.parentNode=this;}};
  const app = {querySelector:selector=>selector.startsWith('.topbar .audio-topbar-actions')?host:null};
  const pending = [];
  globalThis.document = {documentElement:root,body:{classList:classes()},createElement:()=>button,querySelector:()=>null};
  globalThis.window = {matchMedia:()=>({matches:false}),addEventListener(){}};
  globalThis.getComputedStyle = ()=>({backgroundColor:'rgb(251, 248, 240)'});
  globalThis.localStorage = {setItem(){}};
  globalThis.MutationObserver = class {observe(){}};
  globalThis.requestAnimationFrame = callback=>callback();
  globalThis.setTimeout = callback=>{pending.push(callback);return pending.length;};
  globalThis.clearTimeout = ()=>{};
  globalThis.location = {hash:'#/siswa/beranda'};
  installThemeControl(app);
  assert.equal(root.classList.contains('theme-changing'),false);
  assert.match(button.innerHTML,/theme-toggle__sun/);
  assert.match(button.innerHTML,/theme-toggle__moon/);
  button.onclick();
  assert.equal(root.dataset.theme,'dark');
  assert.equal(root.classList.contains('theme-changing'),true);
  button.onclick();
  assert.equal(root.dataset.theme,'light');
  assert.equal(button.attributes['aria-pressed'],'false');
  pending.at(-1)();
  assert.equal(root.classList.contains('theme-changing'),false);
  document.body.classList.add('reduced-motion');
  button.onclick();
  assert.equal(root.dataset.theme,'dark');
  assert.equal(root.classList.contains('theme-changing'),false);
  for(const [key,value] of Object.entries(globals)){
    if(value===undefined)delete globalThis[key];
    else globalThis[key]=value;
  }
});
