import test from 'node:test';
import assert from 'node:assert/strict';
import {structuredAnswer} from '../src/structured-answer.js';

test('text answers escape content and preserve submitted state',()=>{
 const html=structuredAnswer({tipe:'essay',jawaban:'<script>unsafe</script>',terkirim:true});
 assert.ok(html.includes('&lt;script&gt;'));
 assert.ok(html.includes('disabled'));
 assert.ok(html.includes('dinilai oleh guru'));
 assert.ok(!html.includes('<script>'));
});
test('word arrangement preserves repeated tokens as independent choices',()=>{
 const html=structuredAnswer({tipe:'word_arrangement',penilaian:{kata:['buku','buku','dua']}});
 assert.equal((html.match(/data-word="/g)||[]).length,3);
 assert.ok(html.includes('data-word="0"'));
 assert.ok(html.includes('data-word="1"'));
});
test('matching renders all rows and choices without answer keys',()=>{
 const html=structuredAnswer({tipe:'matching',penilaian:{kiri:['A','B'],kanan:['Apel','Buku']}});
 assert.equal((html.match(/data-match="/g)||[]).length,2);
 assert.equal((html.match(/value="Apel"/g)||[]).length,2);
});
