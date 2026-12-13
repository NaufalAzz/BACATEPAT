import {test} from 'node:test';
import {strict as assert} from 'node:assert';
import {readFile} from 'node:fs/promises';

test('living world persists across routes and pauses when hidden', async () => {
  const listeners = new Map();
  const world = {className:'',dataset:{},setAttribute(){},classList:{toggle(name,value){world.paused = name === 'is-paused' && value;}}};
  let changed;
  globalThis.MutationObserver = class {constructor(callback){changed=callback;} observe() {}};
  globalThis.document = {
    hidden:false,
    createElement:() => world,
    querySelector:(selector)=>selector==='#app .exercise-complete' ? document.result : ({}),
    body:{insertBefore(node){assert.equal(node,world);this.world=node;}},
    addEventListener:(name,listener)=>listeners.set(name,listener),
  };
  globalThis.window = {addEventListener:(name,listener)=>listeners.set(name,listener)};
  globalThis.location = {hash:'#/siswa/beranda'};
  await import('../src/living-world.js');
  assert.equal(document.body.world,world);
  assert.match(world.innerHTML,/living-world__air/);
  assert.doesNotMatch(world.innerHTML,/living-world__literacy|living-world__book/);
  assert.equal(world.dataset.scene,'home');
  location.hash='#/siswa/materi/900502';
  listeners.get('hashchange')();
  assert.equal(world.dataset.scene,'reader');
  location.hash='#/siswa/kerjakan';
  listeners.get('hashchange')();
  assert.equal(world.dataset.scene,'focus');
  document.result={classList:{contains:label=>label==='result-excellent'}};
  changed();
  assert.equal(world.dataset.scene,'result-excellent');
  document.result={classList:{contains:()=>false}};
  changed();
  assert.equal(world.dataset.scene,'result-quiet');
  location.hash='#/guru/soal';
  listeners.get('hashchange')();
  assert.equal(world.dataset.scene,'teacher');
  document.hidden=true;
  listeners.get('visibilitychange')();
  assert.equal(world.paused,true);
  document.hidden=false;
  listeners.get('visibilitychange')();
  assert.equal(world.paused,false);
});

test('ambient motion has meaningful displacement and quiet scenes stay still', async () => {
  const css = await readFile(new URL('../src/living-world.css', import.meta.url), 'utf8');
  assert.match(css, /--world-hill-distance:36px/);
  assert.match(css, /world-hill-far 8s ease-in-out infinite/);
  assert.match(css, /world-hill-near 10s ease-in-out infinite/);
  assert.match(css, /50% \{transform:translateY\(var\(--world-hill-distance\)\)/);
  assert.match(css, /world-drift 14s ease-in-out infinite/);
  assert.match(css, /world-breathe 8s ease-in-out infinite/);
  assert.match(css, /world-halo 8s ease-in-out infinite/);
  assert.match(css, /theme-changing\[data-theme=dark\] \.living-world__moon/);
  assert.match(css, /theme-changing\[data-theme=light\] \.living-world__sun/);
  assert.match(css, /living-world__night \{transition-delay:500ms\}/);
  assert.match(css, /\.living-world\[data-scene=focus\] \.living-world__hill[^\n]*animation:none/);
  assert.match(css, /body\.reduced-motion \.living-world \*[^\n]*animation:none!important/);
});
