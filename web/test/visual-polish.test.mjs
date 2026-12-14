import test from 'node:test';
import assert from 'node:assert/strict';
import {empty} from '../src/ui.js';
import {loadingContent} from '../src/loading-view.js';

test('empty states use a matching icon and keep user text escaped',()=>{
  const search=empty('Belum ada hasil <uji>.','search');
  const assessment=empty('Penilaian menunggu.','assessment');
  assert.match(search,/class="empty-art"/);
  assert.match(search,/<circle cx="10\.5"/);
  assert.match(search,/&lt;uji&gt;/);
  assert.match(assessment,/M7 12h3/);
  assert.doesNotMatch(search,/role="alert"/);
});

test('loading placeholders follow route structure without adding requests',()=>{
  assert.match(loadingContent('/guru/siswa'),/route-loading--table/);
  assert.match(loadingContent('/guru/formulir/materi'),/route-loading--form/);
  assert.match(loadingContent('/siswa/materi/900502'),/route-loading--reader/);
  assert.match(loadingContent('/siswa/beranda'),/route-loading--cards/);
  assert.match(loadingContent('/guru/siswa/900201'),/route-loading--cards/);
  assert.match(loadingContent('/siswa/materi/900502'),/aria-hidden="true"/);
});
