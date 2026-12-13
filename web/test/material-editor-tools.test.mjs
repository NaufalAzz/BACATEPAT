import test from 'node:test';
import assert from 'node:assert/strict';
import {ensureBlockIds,youtubePreview,recoveryKey} from '../src/material-editor-tools.js';

test('video links accept watch, share, short and embed forms without trusting other hosts',()=>{
  for(const url of [
    'https://www.youtube.com/watch?v=abcdefghijk',
    'https://youtu.be/abcdefghijk',
    'https://www.youtube.com/shorts/abcdefghijk',
    'https://www.youtube-nocookie.com/embed/abcdefghijk',
  ])assert.equal(youtubePreview(url)?.id,'abcdefghijk');
  for(const url of ['http://youtu.be/abcdefghijk','https://youtube.com.evil.test/watch?v=abcdefghijk','https://user@youtube.com/watch?v=abcdefghijk','javascript:alert(1)'])assert.equal(youtubePreview(url),null);
});

test('block identifiers are unique and existing legacy fields survive',()=>{
  const rows=ensureBlockIds([{id:'kept',jenis:'text',teks:'A',legacy:{x:1}},{id:'kept',jenis:'youtube',url:'https://youtu.be/abcdefghijk'},{jenis:'text',teks:'B'}]);
  assert.equal(new Set(rows.map(row=>row.id)).size,3);
  assert.equal(rows[0].id,'kept');
  assert.deepEqual(rows[0].legacy,{x:1});
  assert.equal(recoveryKey(900001,900502),'bacatepat.material-editor.900001.900502');
});
