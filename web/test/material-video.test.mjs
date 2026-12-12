import test from 'node:test';
import assert from 'node:assert/strict';
import {materialBlocks,materialIntroduction,sourceSection} from '../src/material-library.js';
import {illustrationForStep} from '../src/material-animation.js';

test('animation keeps the original fish illustration until another illustration replaces it',()=>{
  const steps=[{illustration:'ikan',parts:['i','k','a','n']},{parts:['i','k','a','n']},{illustration:'buku',parts:['b','u','k','u']}];
  assert.equal(illustrationForStep(steps,0),'ikan');
  assert.equal(illustrationForStep(steps,1),'ikan');
  assert.equal(illustrationForStep(steps,2),'buku');
});

test('student page and teacher preview share the draft introduction',()=>{
  const html=materialIntroduction({title:'Mengenal bunyi awal',description:'Amati huruf pada kata.',objectives:'Membedakan huruf awal.',aspect_code:'huruf',level:1,estimated_minutes:8});
  assert.match(html,/Mengenal bunyi awal/);
  assert.match(html,/Yang akan kita pelajari/);
  assert.match(html,/8 menit/);
});

test('published learning animations are structured across all four aspects',async()=>{
  const {readFile}=await import('node:fs/promises');
  const data=JSON.parse(await readFile(new URL('../../database/datasets/literacy/material_refinements.json',import.meta.url)));
  assert.equal(Object.keys(data.active).length,12);
  const aspects=new Set();
  for(const [id,material] of Object.entries(data.active)){
    const animations=material.blocks.filter(b=>b.jenis==='animation');
    assert.equal(animations.length,1,`material ${id}`);
    const animation=animations[0];aspects.add(animation.animation_type);
    assert.ok(animation.steps.length>=3);
    for(const step of animation.steps){assert.ok(step.caption);assert.ok(step.parts.length);assert.ok(step.focus>=0&&step.focus<step.parts.length);}
    const html=materialBlocks(material.blocks,animation.animation_type);
    assert.match(html,/Animasi Pembelajaran/);
    assert.match(html,/data-play/);
    assert.match(html,/data-replay/);
  }
  assert.deepEqual([...aspects].sort(),['huruf','kalimat','kata','suku_kata']);
});

test('YouTube embed sends only origin cross-site and offers a watch-page fallback',()=>{
  const html=materialBlocks([{jenis:'youtube',url:'https://youtu.be/aDyvQzT3rhk'}]);
  assert.match(html,/src="https:\/\/www.youtube-nocookie.com\/embed\/aDyvQzT3rhk"/);
  assert.match(html,/referrerpolicy="strict-origin-when-cross-origin"/);
  assert.match(html,/href="https:\/\/www.youtube.com\/watch\?v=aDyvQzT3rhk"/);
  assert.match(html,/sandbox="allow-scripts allow-same-origin allow-presentation"/);
  assert.match(html,/Tonton di YouTube/);
  assert.doesNotMatch(html,/autoplay=1/);
});

test('Untrusted URLs cannot become embedded video sources',()=>{
  const html=materialBlocks([{jenis:'youtube',url:'https://evil.test/aDyvQzT3rhk'}]);
  assert.doesNotMatch(html,/evil.test/);
});

test('Text lessons keep examples, practice, and attribution readable',()=>{
  const html=materialBlocks([{jenis:'text',keterangan:'Lihat contoh',teks:'Contoh dan pembahasan\nBuku diawali b. Baca lagi buku.',sumber:'https://repositori.kemendikdasmen.go.id/35908/'}]);
  assert.match(html,/<p class="library-stage-label">Lihat Contoh<\/p>/);
  assert.match(html,/library-example-line">Buku diawali b\./);
  assert.match(html,/Baca lagi buku\./);
  assert.doesNotMatch(html,/library-source/);
  assert.match(sourceSection([{sumber:'https://repositori.kemendikdasmen.go.id/35908/'}]),/<details class="library-sources">/);
  assert.doesNotMatch(html,/Contoh dan pembahasan/);
});

test('Stored letter and syllable examples become demonstrations without invented answers',()=>{
  const letter=materialBlocks([{jenis:'text',keterangan:'Lihat contoh',teks:'Contoh dan pembahasan\nKata sapu dimulai dengan s. Baca kata itu.'}],'huruf');
  assert.match(letter,/library-demo-word/);
  assert.match(letter,/Kata sapu dimulai dengan s/);
  const syllable=materialBlocks([{jenis:'text',keterangan:'Lihat contoh',teks:'Contoh dan pembahasan\nBa dan ju membentuk baju.'}],'suku_kata');
  assert.match(syllable,/library-demo-syllable/);
  assert.match(syllable,/baju/);
  const unsupported=materialBlocks([{jenis:'text',keterangan:'Lihat contoh',teks:'Baca tulisan ini.'}],'suku_kata');
  assert.doesNotMatch(unsupported,/library-demo-syllable/);
});

test('letter illustration uses the actual example word and its first indicated position',()=>{
  const html=materialBlocks([{jenis:'text',keterangan:'Lihat pola',teks:'Pada buku, huruf pertama adalah b dan huruf terakhir adalah u. Tunjuk kedua ujung kata sebelum menyebutkannya.'}],'huruf');
  assert.match(html,/aria-label="Contoh kata buku"/);
  assert.match(html,/<span class="is-marked">b<\/span>/);
  assert.doesNotMatch(html,/Contoh kata sebelum/);
});

test('word example prefers Buku over an incidental later kata menyebut phrase',()=>{
  const html=materialBlocks([{jenis:'text',keterangan:'Lihat contoh',teks:'Contoh dan pembahasan\nBuku memuat tulisan atau gambar. Pensil digunakan untuk menulis. Ketiga kata menyebut benda yang berbeda.'}],'kata');
  assert.match(html,/library-demo-vocabulary/);
  assert.match(html,/<strong>Buku<\/strong>/);
  assert.doesNotMatch(html,/<strong>menyebut<\/strong>/);
});

test('instruction verbs are not presented as vocabulary examples',()=>{
  const html=materialBlocks([{jenis:'text',keterangan:'Lihat pola',teks:'Lihat benda di sekitarmu. Baca namanya dengan suara jelas.'}],'kata');
  assert.doesNotMatch(html,/library-demo-vocabulary/);
  assert.match(html,/library-demo-sentence/);
});

test('sentence demo isolates only the actor and action stated in stored content',()=>{
  const html=materialBlocks([{jenis:'text',keterangan:'Lihat contoh',teks:'Contoh dan pembahasan\nPada Bima mencuci tangan, pelakunya Bima dan kegiatannya mencuci tangan. Kalimat itu tidak mengatakan bahwa Bima mencuci baju.'}],'kalimat');
  assert.match(html,/library-demo-actor/);
  assert.match(html,/<span class="library-demo-actor-name">Bima<\/span><span>mencuci tangan<\/span>/);
  assert.match(html,/pelakunya Bima/);
  assert.doesNotMatch(html,/library-demo-actor-name">Kalimat/);
});

test('video guidance labels the original media without changing its source',()=>{
  const html=materialBlocks([{jenis:'youtube',url:'https://youtu.be/aDyvQzT3rhk',keterangan:'Jeda tayangan setelah contoh.'}]);
  assert.match(html,/Video Pembelajaran/);
  assert.match(html,/Jeda tayangan setelah contoh/);
  assert.match(html,/youtube-nocookie.com\/embed\/aDyvQzT3rhk/);
});

test('Existing checking text is a private, ungraded reveal',()=>{
  const html=materialBlocks([{jenis:'text',keterangan:'Periksa bacaan',teks:'Periksa setelah mencoba\nHuruf akhir adalah s.'}],'huruf');
  assert.match(html,/<details class="library-check">/);
  assert.match(html,/Huruf akhir adalah s\./);
  assert.match(html,/data-check="matched"/);
  assert.match(html,/data-check="retry"/);
  assert.match(html,/tidak memengaruhi nilai/);
  assert.doesNotMatch(html,/data-score|type="submit"|data-complete/);
});

test('checking remains in practice and recap presents lesson points',()=>{
  const blocks=[
    {jenis:'text',teks:'Amati huruf pada kata.'},
    {jenis:'text',teks:'Contoh dan pembahasan\nBa dan ju membentuk baju.'},
    {jenis:'text',teks:'Coba bersama pendamping\nBaca bu dan ku.'},
    {jenis:'text',teks:'Periksa setelah mencoba\nBu-ku menjadi buku.'},
    {jenis:'text',keterangan:'Rangkuman',teks:'• Bu dan ku adalah dua suku kata.\n• Baca dari kiri ke kanan.\n• Satukan menjadi buku.\nContoh: bu + ku = buku.\nTips: Baca ulang kata utuh.'},
  ];
  const html=materialBlocks(blocks,'suku_kata');
  for(const label of ['Pahami Dulu','Lihat Contoh','Coba Sendiri','Rangkuman'])assert.match(html,new RegExp(label));
  assert.match(html,/library-demo-syllable/);
  assert.match(html,/Cocokkan bacaanmu/);
  assert.match(html,/library-stage-try[^]*library-check/);
  assert.match(html,/library-summary-points/);
  assert.match(html,/Bu dan ku adalah dua suku kata/);
  assert.equal(blocks[1].teks,'Contoh dan pembahasan\nBa dan ju membentuk baju.');
});

test('stored worked examples create interactive visual boards without a score request',()=>{
  const letter=materialBlocks([
    {jenis:'text',teks:'Bacalah tulisan dari kiri ke kanan.'},
    {jenis:'text',teks:'Contoh dan pembahasan\nKata sapu dimulai dengan s.'},
  ],'huruf');
  assert.match(letter,/library-study-board/);
  assert.match(letter,/Ketuk huruf awal/);
  assert.match(letter,/data-answer="0"/);
  assert.match(letter,/data-choice="3"/);
  assert.doesNotMatch(letter,/data-score|type="submit"/);
  const syllable=materialBlocks([
    {jenis:'text',teks:'Suku kata adalah bagian kata.'},
    {jenis:'text',teks:'Contoh dan pembahasan\nBa dan ju membentuk baju.'},
  ],'suku_kata');
  assert.match(syllable,/Bangun kata <strong>baju<\/strong>/);
  const sentence=materialBlocks([
    {jenis:'text',teks:'Kalimat menyampaikan informasi.'},
    {jenis:'text',teks:'Contoh dan pembahasan\nPada Bima mencuci tangan, pelakunya Bima dan kegiatannya mencuci tangan.'},
  ],'kalimat');
  assert.match(sentence,/Siapa yang melakukan kegiatan/);
});

test('letter comparison examples and guided practice use only stored words',()=>{
  const pair=materialBlocks([{jenis:'text',teks:'Perhatikan huruf kapital.'},{jenis:'text',teks:'Contoh dan pembahasan\nB dan b adalah pasangan.'}],'huruf');
  assert.match(pair,/Satu huruf, dua bentuk/);
  const contrast=materialBlocks([{jenis:'text',teks:'Lihat perubahan huruf.'},{jenis:'text',teks:'Contoh dan pembahasan\nPita dan peta memiliki huruf awal serta akhir yang sama.'}],'huruf');
  assert.match(contrast,/Bandingkan bentuk kedua kata/);
  assert.match(contrast,/class="is-marked">i/);
  const practice=materialBlocks([{jenis:'text',teks:'Coba bersama pendamping\nBaca kata bus, botol, dan atap. Tunjuk huruf terakhir.'}],'huruf');
  assert.match(practice,/data-practice-word="bus"/);
  assert.match(practice,/data-practice-word="atap"/);
  const noPronoun=materialBlocks([{jenis:'text',teks:'Coba bersama pendamping\nPilih kata yang sesuai, lalu baca kata itu.'}],'kata');
  assert.doesNotMatch(noPronoun,/Kata yang kamu baca/);
});
