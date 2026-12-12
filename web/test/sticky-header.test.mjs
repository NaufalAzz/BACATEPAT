import test from 'node:test';
import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import {installStickyHeader} from '../src/sticky-header.js';

test('shared header reacts to scroll without attaching to individual pages',()=>{
  const listeners=new Map(),classes=new Set();
  const view={scrollY:0,addEventListener:(name,fn,options)=>{assert.equal(name,'scroll');assert.equal(options.passive,true);listeners.set(name,fn);},removeEventListener:(name,fn)=>{if(listeners.get(name)===fn)listeners.delete(name);}};
  const body={classList:{toggle:(name,on)=>on?classes.add(name):classes.delete(name)}};
  const cleanup=installStickyHeader(view,body);
  assert.equal(classes.has('header-scrolled'),false);
  view.scrollY=120;listeners.get('scroll')();
  assert.equal(classes.has('header-scrolled'),true);
  view.scrollY=0;listeners.get('scroll')();
  assert.equal(classes.has('header-scrolled'),false);
  cleanup();assert.equal(listeners.size,0);
});

test('sticky rules target only the shared shell header',()=>{
  const css=readFileSync(new URL('../src/styles.css',import.meta.url),'utf8');
  assert.match(css,/\.shell>\.topbar\{position:sticky;top:0/);
  assert.match(css,/body\.header-scrolled \.shell>\.topbar/);
  assert.doesNotMatch(css,/\.fullbar\{position:sticky/);
});
