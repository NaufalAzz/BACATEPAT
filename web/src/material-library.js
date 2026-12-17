import {audioPreferences} from './audio-preferences.js';
import {escape as esc, title, field, textarea, select, checkbox, link, aspect, errorHTML, bindForm, formHTML, empty} from './ui.js';
import {narrationControl, bindNarration} from './narration.js';
import {animationBlock,bindMaterialAnimations,stopMaterialAnimations} from './material-animation.js';
import {soundEffects} from './sound-runtime.js';
import {renderMaterialEditor} from './material-editor.js';
import {adaptiveStudentHTML} from './adaptive-learning.js';
const kinds={text:'Teks bacaan',animation:'Animasi Pembelajaran',image:'Gambar',video:'Video',youtube:'YouTube',audio:'Audio',pdf:'Dokumen PDF'};
const safeMediaUrl=(value,youtube=false)=>{try{const u=new URL(value);if(u.protocol!=='https:'||u.username||u.password)return '';if(!youtube)return u.href;if(!['youtube.com','www.youtube.com','youtu.be','www.youtube-nocookie.com'].includes(u.hostname))return '';const id=u.hostname==='youtu.be'?u.pathname.slice(1):u.searchParams.get('v')||u.pathname.split('/').at(-1);return /^[\w-]{11}$/.test(id)?`https://www.youtube-nocookie.com/embed/${id}`:'';}catch{return '';}};
const parseBlocks=m=>{const blocks=typeof m.content_blocks==='string'?JSON.parse(m.content_blocks):m.content_blocks;return Array.isArray(blocks)&&blocks.length?blocks:[{jenis:'text',teks:m.content||''}];};
let cleanup=()=>{};
let newlyCompletedMaterial=null;
export function closeMaterialMedia(){cleanup();stopMaterialAnimations();cleanup=()=>{};}
export function materialPathProgress(path,aspectCode='',level=null){
  const rows=path.filter(m=>(!aspectCode||m.aspect_code===aspectCode)&&(level===null||Number(m.level)===level));
  const completed=rows.filter(m=>m.completed_at!=null).length;
  return {completed,total:rows.length,ratio:rows.length?completed/rows.length:0};
}
export const materialProgressPercent=stat=>new Intl.NumberFormat('id-ID',{maximumFractionDigits:1}).format((stat.total?stat.completed/stat.total:0)*100);
export function materialProgressMarkup(stat,level,label=`Tingkat ${level} selesai`){
  const ratio=stat.total?Math.max(0,Math.min(1,stat.completed/stat.total)):0;
  return `<svg class="library-progress" viewBox="0 0 100 10" preserveAspectRatio="none" role="progressbar" aria-label="${esc(label)}" aria-valuenow="${stat.completed}" aria-valuemin="0" aria-valuemax="${stat.total}"><rect class="library-progress-track" x="0" y="0" width="100" height="10" rx="5"/><rect class="library-progress-fill" x="0" y="0" width="${ratio*100}" height="10" rx="5"/></svg>`;
}
export function journeyConnector(rows,index){
  const current=Boolean(rows[index]?.completed_at);
  const previous=index>0&&current&&Boolean(rows[index-1]?.completed_at);
  const next=index<rows.length-1&&current&&Boolean(rows[index+1]?.completed_at);
  return `<svg class="library-journey-connector" viewBox="0 0 54 100" preserveAspectRatio="none" aria-hidden="true" focusable="false">${index>0?`<path class="${previous?'is-complete':''}" d="M27 0 C27 18 14 32 27 50"/>`:''}${index<rows.length-1?`<path class="${next?'is-complete':''}" d="M27 50 C40 68 27 82 27 100"/>`:''}</svg>`;
}
export function journeyMark(code,material={}){
  if(code==='huruf')return '<svg class="journey-illustration" viewBox="0 0 52 52" aria-hidden="true"><rect class="tile tile-back" x="23" y="17" width="24" height="28" rx="7"/><rect class="tile tile-front" x="5" y="8" width="29" height="33" rx="8"/><text class="glyph glyph-large" x="19.5" y="31" text-anchor="middle">A</text><text class="glyph glyph-small" x="37" y="36" text-anchor="middle">a</text></svg>';
  if(code==='suku_kata')return '<svg class="journey-illustration" viewBox="0 0 52 52" aria-hidden="true"><rect class="tile tile-front" x="4" y="11" width="21" height="27" rx="7"/><rect class="tile tile-back" x="27" y="11" width="21" height="27" rx="7"/><text class="glyph" x="14.5" y="30" text-anchor="middle">b</text><text class="glyph" x="37.5" y="30" text-anchor="middle">a</text><path class="join" d="M12 43 Q26 50 40 43"/></svg>';
  if(code==='kata'){
    const text=[material.title,material.description,material.content].filter(Boolean).join(' ').toLowerCase();
    const word=text.match(/\b(buku|ikan|bola|pensil|sapu|mata|pintu)\b/u)?.[1];
    return word?vocabularyIllustration(word):'<svg class="journey-illustration" viewBox="0 0 52 52" aria-hidden="true"><path class="word-book" d="M8 10c7-2 13-1 18 3 5-4 11-5 18-3v31c-7-2-13-1-18 3-5-4-11-5-18-3z"/><path class="word-lines" d="M13 20h8m-8 7h8m10-7h8m-8 7h8M26 13v31"/></svg>';
  }
  if(code==='kalimat')return '<svg class="journey-illustration" viewBox="0 0 52 52" aria-hidden="true"><rect class="sentence-paper" x="5" y="7" width="42" height="38" rx="8"/><path class="sentence-word" d="M12 18h10m4 0h13M12 27h17m4 0h6M12 36h21"/><circle class="sentence-dot" cx="39" cy="36" r="2"/></svg>';
  return '';
}
export const materialCardDescription=m=>String(m.description?.trim()||m.content?.trim()||'Buka materi untuk belajar.').replace(/\s+/gu,' ').trim();
export function nextMaterialInPath(path,currentId,aspectCode=''){
  const rows=path.filter(m=>!aspectCode||m.aspect_code===aspectCode);
  const index=rows.findIndex(m=>Number(m.id)===Number(currentId));
  return [...rows.slice(index+1),...rows.slice(0,index+1)].find(m=>m.completed_at==null)||null;
}
export const readingCompletionEligible=(engaged,reachedEnd,elapsedMs)=>engaged&&reachedEnd&&elapsedMs>=12000;

function youtubeBlock(b,i){const url=safeMediaUrl(b.url,true);if(!url)return '<p role="status">Tautan video tidak valid.</p>';return `<iframe title="Video pembelajaran ${i+1}" src="${esc(url)}" loading="lazy" referrerpolicy="strict-origin-when-cross-origin" allow="fullscreen; encrypted-media; picture-in-picture" allowfullscreen sandbox="allow-scripts allow-same-origin allow-presentation"></iframe><a class="btn outline" href="https://www.youtube.com/watch?v=${esc(url.split('/').at(-1))}" target="_blank" rel="noopener noreferrer">Tonton di YouTube &#8599;</a>`;}
export function vocabularyIllustration(word){
  const shapes={
    buku:'<path d="M4 6c5-2 8-1 10 1v13c-2-2-5-3-10-1V6Zm20 0c-5-2-8-1-10 1v13c2-2 5-3 10-1V6Z"/>',
    ikan:'<path d="M4 14c5-8 15-8 20 0-5 8-15 8-20 0Zm3 0-4-4v8l4-4Z"/><circle cx="18" cy="12" r="1"/>',
    bola:'<circle cx="14" cy="14" r="11"/><path d="m10 8 4-2 4 2 1 5-5 4-5-4 1-5Zm-1 5-5 2m15-2 5 2m-10 2v8"/>',
    pensil:'<path d="m5 23 2-7L20 3l5 5-13 13-7 2Zm2-7 5 5M17 6l5 5"/>',
    sapu:'<path d="m19 3-7 14m-4-2 8 4-3 5-8-4 3-5Zm1 3-3 4m6-2-3 4"/>',
    mata:'<path d="M2 14c3-5 7-7 12-7s9 2 12 7c-3 5-7 7-12 7S5 19 2 14Z"/><circle cx="14" cy="14" r="4"/>',
    pintu:'<path d="M6 25V4l16-2v23H6Zm0-1h17M18 14h1"/>',
  };
  return shapes[word.toLowerCase()]?`<svg class="library-word-art" viewBox="0 0 28 28" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">${shapes[word.toLowerCase()]}</svg>`:'';
}

function firstWorkedExample(blocks){
  return blocks.find(b=>b.jenis==='text'&&(/contoh|pola|bandingkan/i.test(b.keterangan||'')||/^Contoh dan pembahasan\s*\n/u.test(b.teks||'')))?.teks?.replace(/^Contoh dan pembahasan\s*\n/u,'')||'';
}
function letterPatternBoard(example){
  const pair=example.match(/^([A-Z])\s+dan\s+([a-z])\s+adalah\s+pasangan/u);
  if(pair&&pair[1].toLowerCase()===pair[2])return `<div class="library-study-board"><p class="library-study-title">Satu huruf, dua bentuk</p><div class="library-letter-pair"><span><strong>${esc(pair[1])}</strong><small>Kapital</small></span><b>↔</b><span><strong>${esc(pair[2])}</strong><small>Kecil</small></span></div><p>Keduanya adalah huruf yang sama.</p></div>`;
  const name=example.match(/\bNama\s+([A-Z][a-z]+)\s+diawali\s+([A-Z])\b/u);
  if(name&&name[1][0]===name[2])return `<div class="library-study-board"><p class="library-study-title">Nama diawali huruf kapital</p><div class="library-letter-compare" aria-label="Nama ${esc(name[1])}">${[...name[1]].map((letter,i)=>`<span class="${i===0?'is-marked':''}">${esc(letter)}</span>`).join('')}</div><p>Huruf pertama ${esc(name[1])} adalah ${esc(name[2])}.</p></div>`;
  const compare=example.match(/\b([A-Z][a-z]+)\s+dan\s+([a-z]+)\s+memiliki\s+huruf/i)||example.match(/\bBandingkan\s+kata\s+([a-z]+)\s+dan\s+([a-z]+)/i);
  if(compare&&compare[1].length===compare[2].length&&compare[1].length<=10){const a=compare[1],b=compare[2];return `<div class="library-study-board"><p class="library-study-title">Bandingkan bentuk kedua kata</p><div class="library-letter-compare" aria-label="Kata ${esc(a)}">${[...a].map((letter,i)=>`<span class="${letter.toLowerCase()!==b[i].toLowerCase()?'is-marked':''}">${esc(letter)}</span>`).join('')}</div><div class="library-letter-compare" aria-label="Kata ${esc(b)}">${[...b].map((letter,i)=>`<span class="${letter.toLowerCase()!==a[i].toLowerCase()?'is-marked':''}">${esc(letter)}</span>`).join('')}</div><p>Perhatikan posisi huruf yang berbeda.</p></div>`;}
  return '';
}
function studyBoard(aspect,example){
  if(!example)return '';
  if(aspect==='huruf'){
    const word=example.match(/(?:^|[.!?]\s+)(?:Pada\s+)?kata\s+([a-z]{2,})\b/i)?.[1]||example.match(/^Pada\s+([a-z]{2,}),\s+huruf\b/i)?.[1]||example.match(/^([A-Z][a-z]+)\s+dimulai\s+dengan\s+[a-z]\b/u)?.[1];
    if(!word)return letterPatternBoard(example);
    return `<div class="library-study-board" data-answer="0" data-next-answer="${word.length-1}" data-feedback="${esc(`Benar, ${word[0].toLowerCase()} adalah huruf awal ${word}.`)}" data-next-feedback="${esc(`Tepat, ${word.at(-1).toLowerCase()} adalah huruf akhir ${word}.`)}" data-hint="${esc(`Coba lihat sisi kiri kata ${word}.`)}" data-next-hint="${esc(`Coba lihat sisi kanan kata ${word}.`)}"><p class="library-study-title">Amati kata <strong>${esc(word)}</strong></p><p class="library-study-prompt">Ketuk huruf awal pada kata ini.</p><div class="library-study-tiles">${[...word].map((letter,i)=>`<button type="button" data-choice="${i}" aria-label="Huruf ${esc(letter)}, posisi ${i+1} dari ${word.length}">${esc(letter)}</button>`).join('')}</div><p class="library-study-feedback" role="status" aria-live="polite"></p></div>`;
  }
  if(aspect==='suku_kata'){
    const match=example.match(/\b([a-z]{1,5})\s+dan\s+([a-z]{1,5})\s+membentuk\s+([a-z]{2,})\b/i)||example.match(/\b([a-z]{1,5})-([a-z]{1,5})\s+(?:menjadi|dibaca)\s+([a-z]{2,})\b/i);
    if(!match||`${match[1]}${match[2]}`.toLowerCase()!==match[3].toLowerCase())return '';
    return `<div class="library-study-board" data-answer="0" data-feedback="${esc(`Benar, ${match[1]} adalah suku kata pertama ${match[3]}.`)}" data-hint="Baca bagian di sebelah kiri lebih dulu."><p class="library-study-title">Bangun kata <strong>${esc(match[3])}</strong></p><p>Ketuk suku kata pertama.</p><div class="library-study-tiles library-study-syllables"><button type="button" data-choice="0">${esc(match[1])}</button><span aria-hidden="true">+</span><button type="button" data-choice="1">${esc(match[2])}</button><span aria-hidden="true">=</span><strong>${esc(match[3])}</strong></div><p class="library-study-feedback" role="status" aria-live="polite"></p></div>`;
  }
  if(aspect==='kata'){
    const sentence=example.match(/^[^.!?]+[.!?]/u)?.[0]||'';
    const word=sentence.match(/^(?:Pada\s+)?kata\s+([a-z]{2,})\b/i)?.[1]||sentence.match(/^([A-Z][a-z]{2,})\b/u)?.[1];
    if(!word||['Pada','Kata','Contoh','Daftar','Baca','Lihat'].includes(word))return '';
    const art=vocabularyIllustration(word);
    return `<div class="library-study-board library-study-vocabulary"><p class="library-study-title">Kenali kata dalam bacaan</p><div class="library-study-vocab-row">${art}<strong>${esc(word)}</strong></div><p>${esc(sentence)}</p></div>`;
  }
  if(aspect==='kalimat'){
    const actor=example.match(/^Pada\s+([A-Z][a-z]+)\s+([^,!?]+),\s+pelakunya\s+\1\b/iu);
    const sentence=actor?`${actor[1]} ${actor[2]}`:example.match(/^[^.!?]+[.!?]/u)?.[0];
    if(!sentence||sentence.length>100)return '';
    const words=sentence.split(/\s+/u).filter(Boolean);
    return `<div class="library-study-board library-study-sentence" ${actor?`data-answer="${esc(actor[1].toLowerCase())}" data-feedback="${esc(`Benar, ${actor[1]} adalah pelakunya.`)}" data-hint="Cari nama orang yang melakukan kegiatan."`:''}><p class="library-study-title">Baca menurut urutan</p><div class="library-study-tiles">${words.map((word,i)=>actor?`<button type="button" data-choice="${esc(word.replace(/[^a-z]/gi,'').toLowerCase())}">${esc(word)}</button>`:`<span>${esc(word)}</span>`).join('<span class="library-study-arrow" aria-hidden="true">→</span>')}</div>${actor?'<p>Siapa yang melakukan kegiatan? Ketuk namanya.</p><p class="library-study-feedback" role="status" aria-live="polite"></p>':''}</div>`;
  }
  return '';
}
function practiceBoard(aspect,body){
  if(aspect==='huruf'){
    const phrase=body.match(/\bBaca(?:lah)?\s+kata\s+([^.!?]+)/i)?.[1];
    if(!phrase)return '';
    const words=phrase.match(/\b[a-z]{2,}\b/gi)?.filter(w=>!['dan','atau','lalu','dengan','kata'].includes(w.toLowerCase())).slice(0,5)||[];
    if(words.length<2)return '';
    return `<div class="library-practice-board"><p class="library-study-title">Jelajahi huruf dalam kata</p><p>Ketuk satu kata, lalu perhatikan kedua ujungnya.</p><div class="library-practice-choices">${words.map(word=>`<button type="button" data-practice-word="${esc(word)}">${esc(word)}</button>`).join('')}</div><p class="library-practice-feedback" role="status" aria-live="polite"></p></div>`;
  }
  if(aspect==='suku_kata'){
    const match=body.match(/\b(?:Baca|Satukan)\s+([a-z]{1,5})\s+(?:dan|dengan)\s+([a-z]{1,5})\b/i)||body.match(/\b([a-z]{1,5})-([a-z]{1,5})\b/i);
    if(!match)return '';
    return `<div class="library-practice-board"><p class="library-study-title">Baca satu bagian demi satu</p><div class="library-practice-parts"><span>${esc(match[1])}</span><b>+</b><span>${esc(match[2])}</span></div><p>Ucapkan tiap bagian, lalu baca bersama sebagai satu kata.</p></div>`;
  }
  if(aspect==='kata'){
    const word=body.match(/^Baca(?:lah)?\s+(?:kata\s+)?([a-z]{2,})\b/i)?.[1];
    if(!word||['itu','ini','yang','tersebut','lagi','kembali'].includes(word.toLowerCase()))return '';
    return `<div class="library-practice-board library-study-vocabulary"><p class="library-study-title">Kata yang kamu baca</p><div class="library-study-vocab-row">${vocabularyIllustration(word)}<strong>${esc(word)}</strong></div><p>Baca kata ini, lalu lakukan petunjuk di bawahnya.</p></div>`;
  }
  if(aspect==='kalimat'){
    const sentence=body.match(/\bBaca\s+([^.!?]+[.!?])/i)?.[1];
    if(!sentence||sentence.length>100)return '';
    return `<div class="library-practice-board library-study-sentence"><p class="library-study-title">Baca kalimat ini</p><div class="library-study-tiles">${sentence.split(/\s+/u).map(word=>`<span>${esc(word)}</span>`).join('<span class="library-study-arrow" aria-hidden="true">→</span>')}</div><p>Ikuti urutan kata, lalu jawab petunjuk di bawahnya.</p></div>`;
  }
  return '';
}

function lessonDemo(body,aspect){
  if(aspect==='huruf'){
    const word=body.match(/(?:^|[.!?]\s+)(?:Pada\s+)?kata\s+([a-z]{2,})\b/i)?.[1]||body.match(/^Pada\s+([a-z]{2,}),\s+huruf\b/i)?.[1];
    const explicit=body.match(/\b(?:huruf\s+(?:pertama|terakhir|awal|akhir)\s+(?:adalah\s+)?|dimulai\s+dengan\s+)([a-z])\b/i)?.[1];
    if(word){const direction=body.match(/\bhuruf\s+(pertama|awal|terakhir|akhir)\b/i)?.[1]||'';const last=/^(terakhir|akhir)$/i.test(direction);return `<div class="library-demo library-demo-letter" aria-label="Contoh kata ${esc(word)}">${vocabularyIllustration(word)}<span class="library-demo-word">${[...word].map((letter,i)=>`<span class="${(last?i===word.length-1:i===0)?'is-marked':''}">${esc(letter)}</span>`).join('')}</span>${explicit?`<span class="library-demo-pair">${esc(explicit.toUpperCase())}<small>huruf kapital</small> ${esc(explicit.toLowerCase())}<small>huruf kecil</small></span>`:''}</div>`;}
  }
  if(aspect==='suku_kata'){
    const parts=body.match(/\b([a-z]{1,5})\s+dan\s+([a-z]{1,5})\s+membentuk\s+([a-z]{2,})\b/i);
    if(parts&&`${parts[1]}${parts[2]}`.toLowerCase()===parts[3].toLowerCase())return `<div class="library-demo library-demo-syllable" aria-label="${esc(parts[1])} dan ${esc(parts[2])} membentuk ${esc(parts[3])}"><span>${esc(parts[1])}</span><b>+</b><span>${esc(parts[2])}</span><b>=</b><strong>${esc(parts[3])}</strong></div>`;
    const joined=body.match(/\b([a-z]{1,5})-([a-z]{1,5})\s+menjadi\s+([a-z]{2,})\b/i);
    if(joined&&`${joined[1]}${joined[2]}`.toLowerCase()===joined[3].toLowerCase())return `<div class="library-demo library-demo-syllable" aria-label="${esc(joined[1])} dan ${esc(joined[2])} menjadi ${esc(joined[3])}"><span>${esc(joined[1])}</span><b>+</b><span>${esc(joined[2])}</span><b>=</b><strong>${esc(joined[3])}</strong></div>`;
  }
  if(aspect==='kata'){
    const sentence=body.match(/^[^.!?]+[.!?]/u)?.[0]||body;
    const direct=sentence.match(/^(?:Pada\s+)?kata\s+([a-z]{2,})\b/i)?.[1];
    const initial=sentence.match(/^([A-Z][a-z]{2,})\b/u)?.[1];
    const word=direct||(initial&&!['Pada','Kata','Contoh','Daftar','Lihat','Baca','Amati','Perhatikan','Tunjuk','Bandingkan','Coba','Sebutkan'].includes(initial)?initial:null);
    if(word)return `<div class="library-demo library-demo-vocabulary">${vocabularyIllustration(word)}<strong>${esc(word)}</strong><span>${esc(sentence)}</span></div>`;
    if(sentence&&sentence.length<=130)return `<blockquote class="library-demo library-demo-sentence">${esc(sentence)}</blockquote>`;
  }
  if(aspect==='kalimat'){
    const actor=body.match(/^Pada\s+([A-Z][a-z]+)\s+([^,!?]+),\s+pelakunya\s+\1\b/iu);
    if(actor)return `<blockquote class="library-demo library-demo-sentence library-demo-actor"><span class="library-demo-actor-name">${esc(actor[1])}</span><span>${esc(actor[2])}</span></blockquote>`;
    const sentence=body.match(/^[^.!?]+[.!?]/u)?.[0];
    if(sentence&&sentence.length<=110)return `<blockquote class="library-demo library-demo-sentence">${esc(sentence)}</blockquote>`;
  }
  return '';
}
function readingParagraphs(text){
  const sentences=text.trim().split(/(?<=[.!?])\s+/u).filter(Boolean);
  const groups=sentences.length>=4?Array.from({length:Math.ceil(sentences.length/2)},(_,i)=>sentences.slice(i*2,i*2+2).join(' ')):[text];
  return groups.map(part=>`<p class="material-content">${esc(part)}</p>`).join('');
}
function summaryMarkup(body){
  const lines=body.split(/\r?\n/u).map(line=>line.trim()).filter(Boolean);
  const points=lines.filter(line=>line.startsWith('• ')).map(line=>line.slice(2));
  if(!points.length)return readingParagraphs(body);
  const example=lines.find(line=>line.startsWith('Contoh: '))?.slice(8);
  const tip=lines.find(line=>line.startsWith('Tips: '))?.slice(6);
  return `<ul class="library-summary-points">${points.map(point=>`<li>${esc(point)}</li>`).join('')}</ul>${example?`<p class="library-summary-example"><strong>Contoh</strong> ${esc(example)}</p>`:''}${tip?`<p class="library-summary-tip">${esc(tip)}</p>`:''}`;
}
function lessonText(block,aspect,index,example){
  const raw=String(block.teks||'');
  const prefix=raw.match(/^(Contoh dan pembahasan|Coba bersama pendamping|Periksa setelah mencoba)\s*\n/u)?.[1]||'';
  const heading=block.keterangan||prefix;
  const body=prefix?raw.slice(raw.indexOf('\n')+1):raw;
  const stage=/pahami|kenali/i.test(heading)?'understand':/contoh|bandingkan|pola/i.test(heading)?'example':/rangkuman|ingat/i.test(heading)?'summary':/coba|latih|periksa/i.test(heading)?'try':index===0?'understand':'read';
  const label={understand:'Pahami Dulu',example:'Lihat Contoh',try:'Coba Sendiri',summary:'Rangkuman'}[stage]||heading;
  const emphasis=stage==='example';
  const first=emphasis?body.match(/^([^.!?]+[.!?])(?:\s+|$)/u):null;
  const demo=emphasis?lessonDemo(body,aspect):'';
  const content=first&&!demo?body.slice(first[0].length):body;
  return `<section class="library-block library-lesson library-stage-${stage}" aria-label="${esc(label)}">${label?`<p class="library-stage-label">${esc(label)}</p>`:''}${heading&&heading!==prefix&&heading.toLowerCase()!==label.toLowerCase()?`<h3>${esc(heading)}</h3>`:''}${stage==='understand'?studyBoard(aspect,example):''}${demo}${stage==='try'&&!/periksa/i.test(heading)?practiceBoard(aspect,body):''}${first&&!demo?`<p class="library-example-line">${esc(first[1])}</p>`:''}${/periksa/i.test(heading)?`<details class="library-check"><summary>Cocokkan bacaanmu</summary>${readingParagraphs(content)}<div class="library-check-actions" aria-label="Cek pemahaman pribadi"><button type="button" data-check="matched">Sudah sesuai</button><button type="button" data-check="retry">Coba baca lagi</button></div><p class="library-check-feedback" role="status" aria-live="polite"></p><small>Latihan ini tidak memengaruhi nilai.</small></details>`:stage==='summary'?summaryMarkup(content):readingParagraphs(content)}</section>`;
}
export function materialBlocks(blocks,learningAspect){const example=firstWorkedExample(blocks);return blocks.map((b,i)=>b.jenis==='text'?lessonText(b,learningAspect,i,example):b.jenis==='animation'?animationBlock(b):`<figure class="library-block library-media">${['youtube','video'].includes(b.jenis)?'<p class="library-media-label">Video Pembelajaran</p>':''}${b.jenis==='youtube'?youtubeBlock(b,i):b.jenis==='video'?`<video controls preload="none" src="${esc(safeMediaUrl(b.url))}"></video>`:`<div data-attachment="${esc(b.lampiran_id)}" data-kind="${esc(b.jenis)}" data-alt="${esc(b.alt||'Ilustrasi materi')}" role="status">Memuat lampiran…</div>`}${b.keterangan||b.deskripsi?`<figcaption>${b.keterangan?`<strong>${esc(b.keterangan)}</strong>`:''}${b.deskripsi?`<span>${esc(b.deskripsi)}</span>`:''}</figcaption>`:''}</figure>`).join('');}
export function bindMaterialChecks(root){root.querySelectorAll('.library-check').forEach(check=>check.addEventListener('click',event=>{const button=event.target.closest('[data-check]');if(!button)return;check.querySelectorAll('[data-check]').forEach(item=>item.setAttribute('aria-pressed',String(item===button)));check.querySelector('.library-check-feedback').textContent=button.dataset.check==='matched'?'Bagus! Lanjutkan membaca bagian berikutnya.':'Tidak apa-apa. Baca contoh sekali lagi, lalu coba kembali.';}));root.querySelectorAll('.library-study-board[data-answer]').forEach(board=>board.addEventListener('click',event=>{const choice=event.target.closest('[data-choice]');if(!choice||!board.contains(choice))return;const correct=choice.dataset.choice===board.dataset.answer;board.querySelectorAll('[data-choice]').forEach(item=>item.setAttribute('aria-pressed',String(item===choice)));if(correct){choice.classList.add('is-found');board.querySelector('.library-study-feedback').textContent=board.dataset.feedback;if(board.dataset.nextAnswer){board.dataset.answer=board.dataset.nextAnswer;board.dataset.feedback=board.dataset.nextFeedback;board.dataset.hint=board.dataset.nextHint;delete board.dataset.nextAnswer;board.querySelector('.library-study-prompt').textContent='Sekarang ketuk huruf akhir.';}}else board.querySelector('.library-study-feedback').textContent=board.dataset.hint;board.dataset.result=correct?'correct':'retry';}));root.querySelectorAll('.library-practice-board').forEach(board=>board.addEventListener('click',event=>{const choice=event.target.closest('[data-practice-word]');if(!choice||!board.contains(choice))return;board.querySelectorAll('[data-practice-word]').forEach(item=>item.setAttribute('aria-pressed',String(item===choice)));const word=choice.dataset.practiceWord;board.querySelector('.library-practice-feedback').textContent=`${word}: huruf awal ${word[0]}, huruf akhir ${word.at(-1)}.`;}));}
export function sourceSection(blocks){const sources=[...new Map(blocks.filter(b=>b.sumber||b.atribusi).map(b=>[`${b.sumber||''}|${b.atribusi||''}`,b])).values()];return sources.length?`<details class="library-sources"><summary>Sumber dan atribusi bacaan</summary><ul>${sources.map(b=>`<li>${safeMediaUrl(b.sumber)?`<a href="${esc(safeMediaUrl(b.sumber))}" target="_blank" rel="noopener noreferrer">${esc(b.sumber)}</a>`:''}${b.atribusi?`<span>${esc(b.atribusi)}</span>`:''}</li>`).join('')}</ul></details>`:'';}
export function materialIntroduction(m){
  const mark={huruf:'Aa',suku_kata:'a · ba',kata:'baca',kalimat:'Baca.'}[m.aspect_code]||'Aa';
  return `<header class="library-hero"><div class="library-hero-copy"><span class="eyebrow">${esc(aspect[m.aspect_code]||'Materi')} · Tingkat ${esc(m.level||1)}${m.estimated_minutes?` · ${esc(m.estimated_minutes)} menit`:''}</span><h1>${esc(m.title||'Tanpa judul')}</h1>${m.description?`<p>${esc(m.description)}</p>`:''}</div><div class="library-hero-mark" aria-hidden="true">${esc(mark)}</div></header>${m.objectives?`<aside class="library-objectives"><span class="library-objective-icon" aria-hidden="true">◎</span><div><strong>Yang akan kita pelajari</strong><p>${esc(m.objectives)}</p></div></aside>`:''}`;
}

export async function hydrateMaterialMedia(root,ctx,{trackGlobally=true}={}){
  const urls=[],epoch=ctx.epoch();let disposed=false;
  const apply=()=>root.querySelectorAll('audio,video').forEach(p=>{p.volume=audioPreferences.effectiveVolume;p.playbackRate=audioPreferences.speed;});
  const stopForNarration=()=>{if(ctx.audio.state==='playing')root.querySelectorAll('audio,video').forEach(p=>p.pause());};
  audioPreferences.addEventListener('change',apply);ctx.audio.addEventListener('change',stopForNarration);
  const priorCleanup=cleanup;const dispose=()=>{if(disposed)return;audioPreferences.removeEventListener('change',apply);ctx.audio.removeEventListener('change',stopForNarration);disposed=true;root.querySelectorAll('audio,video').forEach(x=>{x.pause();x.removeAttribute('src');x.load();});urls.forEach(URL.revokeObjectURL);};
  if(trackGlobally)cleanup=()=>{priorCleanup();dispose();};
  if(root.matches('dialog'))root.addEventListener('close',dispose,{once:true});
  for(const box of root.querySelectorAll('[data-attachment]')){
    try{const blob=await ctx.api.get(`lampiran/${box.dataset.attachment}`,{blob:true});if(disposed||!ctx.isCurrent(epoch)){dispose();return dispose;}const url=URL.createObjectURL(blob);urls.push(url);const kind=box.dataset.kind;
      box.innerHTML=kind==='image'?`<img src="${url}" alt="${esc(box.dataset.alt||'Ilustrasi materi')}">`:kind==='pdf'?`<a href="${url}" target="_blank" rel="noopener" class="btn">Buka dokumen PDF</a>`:`<audio controls preload="metadata" src="${url}"></audio>`;
    }catch(e){if(!disposed)box.innerHTML=errorHTML(e);}
  }
  apply();
  root.querySelectorAll('audio,video').forEach(player=>player.addEventListener('play',()=>{ctx.audio.stop();root.querySelectorAll('audio,video').forEach(other=>{if(other!==player)other.pause();});}));
  return dispose;
}

function organizeStudentReader(root,m,blocks){
  root.classList.add('is-student');
  const layout=document.createElement('div');layout.className='library-reader-layout';
  const main=document.createElement('div');main.className='library-reader-main';
  const aside=document.createElement('aside');aside.className='library-reader-aside';aside.setAttribute('aria-label','Panduan materi');
  const back=root.querySelector(':scope > .text-btn'),hero=root.querySelector(':scope > .library-hero');
  (hero||back)?.after(layout);layout.append(aside,main);
  const objectives=root.querySelector(':scope > .library-objectives');
  for(const child of [...root.children])if(child!==back&&child!==hero&&child!==layout&&child!==objectives)main.append(child);
  if(objectives)aside.append(objectives);
  const reading=main.querySelector('.library-reading');
  const items=[];
  [...reading.children].forEach((block,index)=>{
    const source=blocks[index];
    if(!source)return;
    block.id=`reader-block-${index}`;
    const label=source.jenis==='youtube'||source.jenis==='video'?'Video pembelajaran':source.jenis==='animation'?source.keterangan||'Animasi pembelajaran':source.keterangan||'';
    if(/video|animasi|pahami|contoh|coba|rangkuman/i.test(label)&&!items.some(item=>item.label===label))items.push({index,label});
  });
  if(items.length){
    const nav=document.createElement('nav');nav.className='library-reader-contents';nav.setAttribute('aria-label','Isi materi');
    nav.innerHTML=`<strong>Isi materi</strong>${items.map(({index,label})=>`<button type="button" data-reader-jump="${index}">${esc(label)}</button>`).join('')}`;
    aside.append(nav);
    nav.addEventListener('click',event=>{const button=event.target.closest('[data-reader-jump]');if(button)reading.children[Number(button.dataset.readerJump)]?.scrollIntoView({behavior:readerScrollBehavior(),block:'start'});});
  }
  const completion=document.createElement('div');completion.className='library-reader-completion';completion.innerHTML=`<strong>Status materi</strong><progress max="1" value="${m.completed_at?1:0}" aria-label="Penyelesaian materi"></progress><span data-reader-completion>${m.completed_at?'Sudah dipelajari':'Belum selesai dipelajari'}</span>`;
  aside.append(completion);
  const toActions=document.createElement('button');toActions.type='button';toActions.className='library-reader-to-actions';toActions.textContent='Ke akhir bacaan';toActions.addEventListener('click',()=>main.querySelector('footer.actions')?.scrollIntoView({behavior:readerScrollBehavior(),block:'start'}));aside.append(toActions);
}
function readerScrollBehavior(){return document.body.classList.contains('reduced-motion')||matchMedia('(prefers-reduced-motion: reduce)').matches?'instant':'smooth';}

export async function materialLibrary(ctx,render){
  const teacher=ctx.user.role==='guru',parts=ctx.route.split('?')[0].split('/'),id=Number(parts[3]),epoch=ctx.epoch();
  if(teacher&&parts[2]==='formulir'){return renderMaterialEditor(ctx,render,Number(new URLSearchParams(ctx.route.split('?')[1]).get('id'))||null,{materialIntroduction,materialBlocks,sourceSection,bindMaterialChecks,bindMaterialAnimations,hydrateMaterialMedia});}
  if(id){
    const response=await ctx.api.get(`${teacher?'guru':'siswa'}/materi/${id}`);const m=response.data;if(!ctx.isCurrent(epoch))return;
    const blocks=parseBlocks(m);
    const path=Array.isArray(response.path)?response.path:[];
    const aspectContext=new URLSearchParams(ctx.route.split('?')[1]||'').get('aspek')||'';
    const next=()=>nextMaterialInPath(path,id,aspectContext);
    const nextAction=()=>m.completed_at?(next()?link(`/siswa/materi/${next().id}${aspectContext?`?aspek=${encodeURIComponent(aspectContext)}`:''}`,'Materi selanjutnya →','btn primary'):link('/siswa/latihan','Coba latihan','btn primary')):'';
    render(`<article class="library-reader">${link(teacher?'/guru/materi':'/siswa/materi','← Semua materi','text-btn')}${materialIntroduction(m)}${m.cover_attachment_id?materialBlocks([{jenis:'image',lampiran_id:m.cover_attachment_id,keterangan:'Sampul bacaan'}]):''}<div class="library-narration" data-audio-state="checking">${narrationControl('material','Dengarkan bacaan')}<p class="library-audio-note" role="status" hidden></p></div><div class="library-reading" data-aspect="${esc(m.aspect_code)}">${materialBlocks(blocks,m.aspect_code)}</div>${sourceSection(blocks)}<footer class="row actions">${teacher?`<button class="btn primary" data-publish>${m.status==='active'?'Arsipkan':'Terbitkan'}</button>`:`<button class="btn ${m.completed_at?'outline':'primary'}" data-complete ${m.completed_at?'disabled':''}>${m.completed_at?'Sudah dipelajari':'Selesai belajar'}</button><span data-next-material>${nextAction()}</span>${m.practice_available?link(`/siswa/materi/${id}?latihan=1`,'Coba latihan terkait →','btn outline'):''}`}</footer><div data-library-error role="status"></div></article>`);
    const root=document.querySelector('.library-reader');
    if(!teacher)organizeStudentReader(root,m,blocks);
    if(teacher)root.querySelector('footer.actions').insertAdjacentHTML('afterbegin',link(`/guru/formulir/materi?id=${id}`,'Ubah materi','btn primary'));
    bindMaterialChecks(root);bindMaterialAnimations(root,blocks,ctx,id);bindNarration(root,ctx,{material:`learning-audio/material/${id}/content`});
    const audioBox=root.querySelector('.library-narration'),audioNote=audioBox.querySelector('.library-audio-note');
    ctx.api.get(`learning-audio/material/${id}/content`).then(({data})=>{if(!root.isConnected||!ctx.isCurrent(epoch))return;if(data.status!=='ready'){audioBox.querySelector('[data-narration]').hidden=true;audioNote.hidden=false;audioNote.textContent=data.status==='pending'?'Audio bacaan sedang disiapkan. Kamu tetap bisa membaca.':'Audio bacaan belum tersedia. Kamu tetap bisa membaca.';}audioBox.dataset.audioState=data.status;}).catch(()=>{if(!root.isConnected||!ctx.isCurrent(epoch))return;audioBox.querySelector('[data-narration]').hidden=true;audioNote.hidden=false;audioNote.textContent='Audio bacaan belum tersedia. Kamu tetap bisa membaca.';});
    root.querySelector('[data-publish]')?.addEventListener('click',async e=>{e.target.disabled=true;try{await ctx.api.patch(`guru/materi/${id}/status`,{status:m.status==='active'?'arsip':'aktif'});ctx.navigate('/guru/materi');}catch(err){root.querySelector('[data-library-error]').innerHTML=errorHTML(err);e.target.disabled=false;}});
    const completeButton=root.querySelector('[data-complete]');
    let completing=false;
    async function finish(){
      if(teacher||m.completed_at||completing||!root.isConnected)return;
      completing=true;completeButton.disabled=true;
      try{
        const response=await ctx.api.post(`siswa/materi/${id}/selesai`);
        if(!root.isConnected||!ctx.isCurrent(epoch))return;
        m.completed_at=response.completed_at;
        const completion=root.querySelector('[data-reader-completion]');if(completion){completion.textContent='Sudah dipelajari';root.querySelector('.library-reader-completion progress').value=1;}
        const entry=path.find(item=>Number(item.id)===id);if(entry)entry.completed_at=response.completed_at;
        completeButton.textContent='Sudah dipelajari';
        root.querySelector('[data-next-material]').innerHTML=nextAction();
        completeButton.classList.replace('primary','outline');
        if(response.newly_completed){
          newlyCompletedMaterial={id,studentId:ctx.user.id};
          completion?.classList.add('motion-just-completed');
          soundEffects.event('material');
        }
      }catch(err){if(root.isConnected){root.querySelector('[data-library-error]').innerHTML=errorHTML(err);completeButton.disabled=false;}}
      finally{completing=false;}
    }
    completeButton?.addEventListener('click',finish);
    if(!teacher&&!m.completed_at){
      const start=Date.now();let interacted=false,ended=false;
      const end=root.querySelector('footer.actions');
      const onInteraction=()=>{interacted=true;check();};
      const check=()=>{if(readingCompletionEligible(interacted,ended,Date.now()-start))void finish();};
      const reading=root.querySelector('.library-reading');
      reading.addEventListener('pointerdown',onInteraction);
      reading.addEventListener('keydown',onInteraction);
      root.addEventListener('wheel',onInteraction,{passive:true});
      root.addEventListener('touchmove',onInteraction,{passive:true});
      const observer=new IntersectionObserver(entries=>{ended=entries.some(entry=>entry.isIntersecting);check();},{threshold:.5});
      observer.observe(end);
      const timer=setInterval(check,1000);
      const previousCleanup=cleanup;
      cleanup=()=>{previousCleanup();observer.disconnect();clearInterval(timer);reading.removeEventListener('pointerdown',onInteraction);reading.removeEventListener('keydown',onInteraction);root.removeEventListener('wheel',onInteraction);root.removeEventListener('touchmove',onInteraction);};
    }

    await hydrateMaterialMedia(root,ctx);return;
  }
  let page=1,filter='',query='',view=localStorage.getItem('bacatepat.material-view')==='list'?'list':'path',sequence=0;
  let adaptive=null;if(!teacher)try{adaptive=(await ctx.api.get('siswa/adaptif')).data;}catch{}
  const collapsed=new Set();
  const names={huruf:'Kenali bentuk huruf',suku_kata:'Gabungkan bunyinya',kata:'Baca kata bermakna',kalimat:'Rangkai cerita'};
  const levelName={1:'Dasar',2:'Menengah',3:'Lanjutan'};
  async function draw(){const run=++sequence;const params=new URLSearchParams({page});if(filter)params.set('aspek',filter);if(query)params.set('q',query);const r=await ctx.api.get(`siswa/materi?${params}`);if(!ctx.isCurrent(epoch)||run!==sequence)return;
    const all=ctx.data.materials||[],path=Array.isArray(r.path)?r.path:[],progress=materialPathProgress(path,filter);
    const recent=[...ctx.data.practice].filter(p=>p.material_id&&all.some(m=>Number(m.id)===Number(p.material_id))).sort((a,b)=>String(b.finished_at||'').localeCompare(String(a.finished_at||'')))[0];
    const continueMaterial=recent&&all.find(m=>Number(m.id)===Number(recent.material_id));
    const categories=Object.entries(aspect).map(([code,label])=>`<button type="button" class="library-category aspect-visual" data-aspect="${code}" data-category="${code}" aria-pressed="${filter===code}"><span class="library-category-mark" aria-hidden="true">${journeyMark(code)}</span><span><strong>${esc(label)}</strong><small>${names[code]} · ${path.filter(m=>m.aspect_code===code).length} materi</small></span></button>`).join('');
    const practiced=m=>ctx.data.practice.some(p=>Number(p.material_id)===Number(m.id));
    const status=m=>m.completed_at?'<span class="library-status is-complete" aria-label="Sudah dipelajari">✓ Sudah dipelajari</span>':nextRecommended&&Number(nextRecommended.id)===Number(m.id)?'<span class="library-status is-next">Langkah berikutnya</span>':practiced(m)?'<span class="library-status is-practiced">◉ Pernah dilatih</span>':'';
    const visiblePath=path.filter(m=>!filter||m.aspect_code===filter);
    const nextRecommended=visiblePath.find(m=>!m.completed_at&&Number(m.id)===Number(adaptive?.recommendation?.material_id))||visiblePath.find(m=>!m.completed_at);
    const completionTicket=newlyCompletedMaterial?.studentId===ctx.user.id;
    const newlyCompleted=view==='path'&&completionTicket&&r.data.some(m=>Number(m.id)===newlyCompletedMaterial.id&&m.completed_at)?newlyCompletedMaterial.id:null;
    const href=m=>`#/siswa/materi/${m.id}${filter?`?aspek=${encodeURIComponent(filter)}`:''}`;
    const card=(m,catalog=false)=>{
      const target=!catalog&&m.completed_at?nextMaterialInPath(path,m.id,filter):null;
      const action=m.completed_at?(catalog?'Pelajari lagi':target?'Materi selanjutnya':'Coba latihan'):practiced(m)?'Buka materi':'Mulai belajar';
      const actionHref=m.completed_at&&!catalog?(target?href(target):'#/siswa/latihan'):href(m);
      return `<article class="library-material-card aspect-visual${catalog?' is-catalog':''}${nextRecommended&&Number(nextRecommended.id)===Number(m.id)?' is-next':''}${m.completed_at?' is-complete':practiced(m)?' is-practiced':''}" data-aspect="${esc(m.aspect_code)}"><a class="library-material-main" href="${href(m)}"><span class="library-node-mark" aria-hidden="true">${journeyMark(m.aspect_code,m)}</span><span class="library-node-copy"><strong>${esc(m.title)}</strong><small>${esc(materialCardDescription(m))}</small><span class="library-material-meta">${esc(aspect[m.aspect_code]||'Materi')} · Tingkat ${esc(m.level||1)}${m.estimated_minutes?` · ${esc(m.estimated_minutes)} menit`:''}</span></span></a><span class="library-material-end">${status(m)}<a class="library-material-action${target?' is-next-material':''}" href="${actionHref}">${action} <span aria-hidden="true">→</span></a></span></article>`;
    };
    const groups=view==='list'?`<div class="library-catalog">${r.data.map(m=>card(m,true)).join('')}</div>`:[1,2,3].map(level=>{const rows=r.data.filter(m=>Number(m.level)===level);if(!rows.length)return '';const stat=materialPathProgress(path,filter,level);return `<section class="library-level${rows.some(m=>Number(m.id)===newlyCompleted)?' motion-just-completed':''}"><button class="library-level-head" data-level="${level}" aria-expanded="${!collapsed.has(level)}"><span class="library-level-title"><span>Tingkat ${level}</span><strong>${levelName[level]}</strong></span><span class="library-level-summary"><strong>${materialProgressPercent(stat)}%</strong><span>${stat.completed} dari ${stat.total} materi selesai</span> <span aria-hidden="true">${collapsed.has(level)?'⌄':'⌃'}</span></span>${materialProgressMarkup(stat,level)}</button>${collapsed.has(level)?'':`<p class="library-level-description">${level===1?'Mulai dari bentuk dan bunyi yang paling dasar.':level===2?'Gabungkan yang sudah kamu kenal untuk membaca lebih lancar.':'Baca dan pahami materi yang lebih panjang.'}</p><div class="library-timeline">${rows.map((m,i)=>`<div class="library-timeline-row${Number(m.id)===newlyCompleted?' motion-just-completed':''}"><span class="library-timeline-track">${journeyConnector(rows,i)}<span class="library-timeline-node${m.completed_at?' is-complete':nextRecommended&&Number(nextRecommended.id)===Number(m.id)?' is-next':practiced(m)?' is-practiced':''}" aria-hidden="true">${m.completed_at?'<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="3" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="m5 12 5 5L20 7"/></svg>':practiced(m)?'◉':i+1}</span></span>${card(m)}</div>`).join('')}</div>`}</section>`;}).join('');
    render(`<section class="library-list library-hub">${title('Baca dan temukan','Materi Belajar')}<p>Jelajahi bacaan yang tersedia untuk kelasmu. Pilih tahap yang ingin kamu pelajari.</p><div class="library-journey-overview${newlyCompleted?' motion-just-completed':''}"><div><strong>${progress.completed} dari ${progress.total} materi dipelajari</strong><span>${materialProgressPercent(progress)}% perjalanan belajar</span></div>${nextRecommended?`<a href="${href(nextRecommended)}" class="library-journey-next">Lanjut belajar <span aria-hidden="true">&rarr;</span></a>`:''}${materialProgressMarkup(progress,'semua','Perjalanan belajar selesai')}</div>${adaptiveStudentHTML(adaptive,true)}${continueMaterial?`<a class="library-continue" href="#/siswa/materi/${continueMaterial.id}"><span>Terakhir dilatih</span><strong>${esc(continueMaterial.title)}</strong><small>Buka kembali bacaan ini</small></a>`:''}<div class="library-categories" aria-label="Aspek belajar">${categories}</div><form class="library-search">${field('q','Cari bacaan',query,'search','maxlength="150"')}<button class="btn primary library-search-submit" type="submit"><svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" aria-hidden="true"><circle cx="11" cy="11" r="7"/><path d="m16 16 5 5"/></svg>Cari</button>${filter?'<button type="button" class="btn outline" data-clear-category>Semua aspek</button>':''}</form><div class="library-list-heading"><span>${filter?esc(aspect[filter]):'Semua materi'} · ${r.total??r.data.length} hasil${r.data.length?` · Progres ${filter?esc(aspect[filter]):'semua aspek'}: ${progress.completed} dari ${progress.total} selesai`:''}</span><div role="group" aria-label="Tampilan materi"><button data-view="path" aria-pressed="${view==='path'}"><span aria-hidden="true">●─●</span> Jalur</button><button data-view="list" aria-pressed="${view==='list'}"><span aria-hidden="true">☷</span> Daftar</button></div></div>${view==='path'&&path.length&&visiblePath.every(m=>m.completed_at)?`<p class="library-path-finished">Semua materi tersedia sudah dipelajari. ${link('/siswa/latihan','Coba latihan →','text-btn')}</p>`:''}${groups||empty('Belum ada materi yang sesuai.','search')}${r.last_page>1?`<div class="row pagination"><button class="btn" data-page="-1" ${page===1?'disabled':''}>Sebelumnya</button><span>Halaman ${page} dari ${r.last_page}</span><button class="btn" data-page="1" ${!r.next_page_url?'disabled':''}>Berikutnya</button></div>`:''}</section>`);
    if(completionTicket)newlyCompletedMaterial=null;
    const redraw=()=>draw().catch(e=>ctx.notice(e.message));
    document.querySelector('.library-search').onsubmit=e=>{e.preventDefault();query=String(new FormData(e.target).get('q')||'').trim();page=1;redraw();};
    document.querySelector('[data-clear-category]')?.addEventListener('click',()=>{filter='';page=1;redraw();});
    document.querySelectorAll('[data-category]').forEach(b=>b.onclick=()=>{filter=filter===b.dataset.category?'':b.dataset.category;page=1;redraw();});
    document.querySelectorAll('[data-view]').forEach(b=>b.onclick=()=>{view=b.dataset.view;localStorage.setItem('bacatepat.material-view',view);redraw();});
    document.querySelectorAll('[data-level]').forEach(b=>b.onclick=()=>{const level=Number(b.dataset.level);if(collapsed.has(level))collapsed.delete(level);else collapsed.add(level);redraw();});
    document.querySelectorAll('[data-page]').forEach(b=>b.onclick=()=>{page+=Number(b.dataset.page);redraw();});
  }await draw();
}

