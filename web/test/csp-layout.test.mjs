import test from 'node:test';
import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';

const source=name=>readFileSync(new URL(`../src/${name}`,import.meta.url),'utf8');

test('student and teacher page markup uses CSP-compatible styling',()=>{
  assert.match(readFileSync(new URL('../tool/server.mjs',import.meta.url),'utf8'),/style-src 'self'/);
  for(const name of ['student.js','teacher.js'])assert.doesNotMatch(source(name),/style="/);
  const css=source('styles.css');
  assert.match(css,/\.journal-score-track-fill\{fill:/);
  assert.match(css,/\.t-support-table \.t-thead\{grid-template-columns:/);
  for(let i=0;i<16;i++)assert.match(css,new RegExp(`\\.t-wave \\.t-wave-bar-${i}\\{height:`));
});
