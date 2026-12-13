import test from 'node:test';
import assert from 'node:assert/strict';
import {materialRow} from '../src/teacher.js';
import {teacherSections} from '../src/teacher-navigation.js';
import {teacherIcon} from '../src/teacher-icons.js';

test('material grid and list rows link to the actual editor without nesting anchors',()=>{
  for(const status of ['active','draft','archived']){
    const html=materialRow({id:900502,title:'Huruf dalam kata',aspect_code:'huruf',level:2,status,content:'Bacaan'});
    assert.match(html,/href="#\/guru\/materi\/900502"/);
    assert.match(html,/href="#\/guru\/formulir\/materi\?id=900502"/);
    assert.equal((html.match(/<a\b/g)||[]).length,2);
    assert.match(html,/aria-label="Ubah materi Huruf dalam kata"/);
  }
});

test('every teacher navigation item has a visible vector icon',()=>{
  for(const [,label,icon] of teacherSections.flatMap(section=>section.items)){
    const html=teacherIcon(icon);
    assert.match(html,/<svg\b[^>]*teacher-nav-icon/);
    assert.match(html,/<(?:path|rect|circle)\b/,label);
    assert.doesNotMatch(html,/<img\b/);
  }
});
