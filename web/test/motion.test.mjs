import test from 'node:test';
import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import {motionReduced,setReducedMotion} from '../src/motion-preferences.js';
import {animateActualCounts} from '../src/motion-values.js';

test('existing profile switch updates motion immediately and keeps its session key',()=>{
  const active=new Set(),stored=new Map(),events=[];
  globalThis.document={body:{classList:{contains:key=>active.has(key),toggle:(key,on)=>on?active.add(key):active.delete(key)}}};
  globalThis.sessionStorage={setItem:(key,value)=>stored.set(key,value)};
  globalThis.matchMedia=()=>({matches:false});
  globalThis.CustomEvent=class{constructor(type,options){this.type=type;this.detail=options.detail;}};
  globalThis.window={dispatchEvent:event=>events.push(event)};
  setReducedMotion(true);
  assert.equal(motionReduced(),true);
  assert.equal(stored.get('bacatepat.reduced-motion'),'true');
  assert.equal(events.at(-1).detail.reduced,true);
  setReducedMotion(false);
  assert.equal(motionReduced(),false);
  assert.equal(stored.get('bacatepat.reduced-motion'),'false');
});

test('system reduced-motion preference takes precedence over enabled motion',()=>{
  globalThis.document={body:{classList:{contains:()=>false}}};
  globalThis.matchMedia=()=>({matches:true});
  assert.equal(motionReduced(),true);
});

test('motion layer keeps controls and chart values immediate when motion is reduced',()=>{
  const css=readFileSync(new URL('../src/motion.css',import.meta.url),'utf8');
  assert.match(css,/body\.reduced-motion \*/);
  assert.match(css,/@media\(prefers-reduced-motion:reduce\)/);
  assert.match(css,/progress::-webkit-progress-value/);
  assert.match(css,/body\.teacher \.teacher-shell/);
});

test('dashboard counts settle on actual API values and reduced motion leaves them untouched',()=>{
  const previous={document:globalThis.document,requestAnimationFrame:globalThis.requestAnimationFrame,cancelAnimationFrame:globalThis.cancelAnimationFrame};
  const node={dataset:{motionCount:'12'},textContent:'12'};
  const root={isConnected:true,querySelectorAll:()=>[node]};
  let frame;
  globalThis.document={hidden:false};
  globalThis.requestAnimationFrame=callback=>{frame=callback;return 1;};
  globalThis.cancelAnimationFrame=()=>{};
  try{
    animateActualCounts(root,{reduced:true});
    assert.equal(frame,undefined);
    animateActualCounts(root);
    assert.equal(typeof frame,'function');
    frame(performance.now()+600);
    assert.equal(node.textContent,'12');
  }finally{
    for(const [key,value] of Object.entries(previous))value===undefined?delete globalThis[key]:globalThis[key]=value;
  }
});
