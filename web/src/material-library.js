import {audioPreferences} from './audio-preferences.js';
import {escape as esc, title, field, textarea, select, checkbox, link, aspect, errorHTML, bindForm, formHTML, empty} from './ui.js';
import {narrationControl, bindNarration} from './narration.js';
import {animationBlock,bindMaterialAnimations,stopMaterialAnimations} from './material-animation.js';
import {soundEffects} from './sound-runtime.js';
const kinds={text:'Teks bacaan',animation:'Animasi Pembelajaran',image:'Gambar',video:'Video',youtube:'YouTube',audio:'Audio',pdf:'Dokumen PDF'};
const safeMediaUrl=(value,youtube=false)=>{try{const u=new URL(value);if(u.protocol!=='https:'||u.username||u.password)return '';if(!youtube)return u.href;if(!['youtube.com','www.youtube.com','youtu.be','www.youtube-nocookie.com'].includes(u.hostname))return '';const id=u.hostname==='youtu.be'?u.pathname.slice(1):u.searchParams.get('v')||u.pathname.split('/').at(-1);return /^[\w-]{11}$/.test(id)?`https://www.youtube-nocookie.com/embed/${id}`:'';}catch{return '';}};
const parseBlocks=m=>typeof m.content_blocks==='string'?JSON.parse(m.content_blocks):m.content_blocks||[{jenis:'text',teks:m.content}];
let cleanup=()=>{};
export function closeMaterialMedia(){cleanup();stopMaterialAnimations();cleanup=()=>{};}
export function materialPathProgress(path,aspectCode='',level=null){
  const rows=path.filter(m=>(!aspectCode||m.aspect_code===aspectCode)&&(level===null||Number(m.level)===level));
  const completed=rows.filter(m=>m.completed_at!=null).length;
  return {completed,total:rows.length,ratio:rows.length?completed/rows.length:0};
}
export const materialProgressPercent=stat=>new Intl.NumberFormat('id-ID',{maximumFractionDigits:1}).format((stat.total?stat.completed/stat.total:0)*100);
export function materialProgressMarkup(stat,level){
  const ratio=stat.total?Math.max(0,Math.min(1,stat.completed/stat.total)):0;
  return `<svg class="library-progress" viewBox="0 0 100 8" preserveAspectRatio="none" role="progressbar" aria-label="Tingkat ${level} selesai" aria-valuenow="${stat.completed}" aria-valuemin="0" aria-valuemax="${stat.total}"><rect class="library-progress-track" x="0" y="0" width="100" height="8" rx="4"/><rect class="library-progress-fill" x="0" y="0" width="${ratio*100}" height="8" rx="4"/></svg>`;
}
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
export function materialBlocks(blocks,learningAspect){const example=firstWorkedExample(blocks);return blocks.map((b,i)=>b.jenis==='text'?lessonText(b,learningAspect,i,example):b.jenis==='animation'?animationBlock(b):`<figure class="library-block library-media">${['youtube','video'].includes(b.jenis)?'<p class="library-media-label">Video Pembelajaran</p>':''}${b.jenis==='youtube'?youtubeBlock(b,i):b.jenis==='video'?`<video controls preload="none" src="${esc(safeMediaUrl(b.url))}"></video>`:`<div data-attachment="${esc(b.lampiran_id)}" data-kind="${esc(b.jenis)}" role="status">Memuat lampiran…</div>`}${b.keterangan?`<figcaption>${esc(b.keterangan)}</figcaption>`:''}</figure>`).join('');}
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
      box.innerHTML=kind==='image'?`<img src="${url}" alt="Ilustrasi materi">`:kind==='pdf'?`<a href="${url}" target="_blank" rel="noopener" class="btn">Buka dokumen PDF</a>`:`<audio controls preload="metadata" src="${url}"></audio>`;
    }catch(e){if(!disposed)box.innerHTML=errorHTML(e);}
  }
  apply();
  root.querySelectorAll('audio,video').forEach(player=>player.addEventListener('play',()=>{ctx.audio.stop();root.querySelectorAll('audio,video').forEach(other=>{if(other!==player)other.pause();});}));
  return dispose;
}

export async function materialLibrary(ctx,render){
  const teacher=ctx.user.role==='guru',parts=ctx.route.split('?')[0].split('/'),id=Number(parts[3]),epoch=ctx.epoch();
  if(teacher&&parts[2]==='formulir'){return materialEditor(ctx,render,Number(new URLSearchParams(ctx.route.split('?')[1]).get('id'))||null);}
  if(id){
    const response=await ctx.api.get(`${teacher?'guru':'siswa'}/materi/${id}`);const m=response.data;if(!ctx.isCurrent(epoch))return;
    const blocks=parseBlocks(m);
    const path=Array.isArray(response.path)?response.path:[];
    const aspectContext=new URLSearchParams(ctx.route.split('?')[1]||'').get('aspek')||'';
    const next=()=>nextMaterialInPath(path,id,aspectContext);
    const nextAction=()=>m.completed_at?(next()?link(`/siswa/materi/${next().id}${aspectContext?`?aspek=${encodeURIComponent(aspectContext)}`:''}`,'Materi selanjutnya →','btn primary'):link('/siswa/latihan','Coba latihan','btn primary')):'';
    render(`<article class="library-reader">${link(teacher?'/guru/materi':'/siswa/materi','← Semua materi','text-btn')}${materialIntroduction(m)}${m.cover_attachment_id?materialBlocks([{jenis:'image',lampiran_id:m.cover_attachment_id,keterangan:'Sampul bacaan'}]):''}<div class="library-narration" data-audio-state="checking">${narrationControl('material','Dengarkan bacaan')}<p class="library-audio-note" role="status" hidden></p></div><div class="library-reading" data-aspect="${esc(m.aspect_code)}">${materialBlocks(blocks,m.aspect_code)}</div>${sourceSection(blocks)}<footer class="row actions">${teacher?`<button class="btn primary" data-publish>${m.status==='active'?'Arsipkan':'Terbitkan'}</button>`:`<button class="btn ${m.completed_at?'outline':'primary'}" data-complete ${m.completed_at?'disabled':''}>${m.completed_at?'Sudah dipelajari':'Selesai belajar'}</button><span data-next-material>${nextAction()}</span>${m.practice_available?link(`/siswa/materi/${id}?latihan=1`,'Coba latihan terkait →','btn outline'):''}`}</footer><div data-library-error role="status"></div></article>`);
    const root=document.querySelector('.library-reader');bindMaterialChecks(root);bindMaterialAnimations(root,blocks,ctx);bindNarration(root,ctx,{material:`learning-audio/material/${id}/content`});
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
        const entry=path.find(item=>Number(item.id)===id);if(entry)entry.completed_at=response.completed_at;
        completeButton.textContent='Sudah dipelajari';
        root.querySelector('[data-next-material]').innerHTML=nextAction();
        completeButton.classList.replace('primary','outline');
        if(response.newly_completed)soundEffects.event('material');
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
  const collapsed=new Set();
  const names={huruf:'Kenali bentuk huruf',suku_kata:'Gabungkan bunyinya',kata:'Baca kata bermakna',kalimat:'Rangkai cerita'};
  const marks={huruf:'Aa',suku_kata:'ba',kata:'buku',kalimat:'Ayo baca.'};
  const levelName={1:'Dasar',2:'Menengah',3:'Lanjutan'};
  async function draw(){const run=++sequence;const params=new URLSearchParams({page});if(filter)params.set('aspek',filter);if(query)params.set('q',query);const r=await ctx.api.get(`siswa/materi?${params}`);if(!ctx.isCurrent(epoch)||run!==sequence)return;
    const all=ctx.data.materials||[],path=Array.isArray(r.path)?r.path:[],progress=materialPathProgress(path,filter);
    const recent=[...ctx.data.practice].filter(p=>p.material_id&&all.some(m=>Number(m.id)===Number(p.material_id))).sort((a,b)=>String(b.finished_at||'').localeCompare(String(a.finished_at||'')))[0];
    const continueMaterial=recent&&all.find(m=>Number(m.id)===Number(recent.material_id));
    const categories=Object.entries(aspect).map(([code,label])=>`<button type="button" class="library-category" data-category="${code}" aria-pressed="${filter===code}"><span class="library-category-mark" aria-hidden="true">${marks[code]}</span><span><strong>${esc(label)}</strong><small>${names[code]} · ${path.filter(m=>m.aspect_code===code).length} materi</small></span></button>`).join('');
    const practiced=m=>ctx.data.practice.some(p=>Number(p.material_id)===Number(m.id));
    const status=m=>m.completed_at?'<span class="library-status is-complete" aria-label="Sudah dipelajari">✓ Sudah dipelajari</span>':practiced(m)?'<span class="library-status is-practiced">◉ Pernah dilatih</span>':'';
    const nextRecommended=path.filter(m=>!filter||m.aspect_code===filter).find(m=>!m.completed_at);
    const href=m=>`#/siswa/materi/${m.id}${filter?`?aspek=${encodeURIComponent(filter)}`:''}`;
    const card=(m,catalog=false)=>{
      const target=!catalog&&m.completed_at?nextMaterialInPath(path,m.id,filter):null;
      const action=m.completed_at?(catalog?'Pelajari lagi':target?'Materi selanjutnya':'Coba latihan'):practiced(m)?'Buka materi':'Mulai belajar';
      const actionHref=m.completed_at&&!catalog?(target?href(target):'#/siswa/latihan'):href(m);
      return `<article class="library-material-card${catalog?' is-catalog':''}${nextRecommended&&Number(nextRecommended.id)===Number(m.id)?' is-next':''}"><a class="library-material-main" href="${href(m)}"><span class="library-node-mark" aria-hidden="true">${marks[m.aspect_code]||'Aa'}</span><span class="library-node-copy"><strong>${esc(m.title)}</strong><small>${esc(m.description||m.content?.slice(0,100)||'Buka materi untuk belajar.')}</small><span class="library-material-meta">${esc(aspect[m.aspect_code]||'Materi')} · Tingkat ${esc(m.level||1)}${m.estimated_minutes?` · ${esc(m.estimated_minutes)} menit`:''}</span></span></a><span class="library-material-end">${status(m)}<a class="library-material-action" href="${actionHref}">${action} <span aria-hidden="true">→</span></a></span></article>`;
    };
    const groups=view==='list'?`<div class="library-catalog">${r.data.map(m=>card(m,true)).join('')}</div>`:[1,2,3].map(level=>{const rows=r.data.filter(m=>Number(m.level)===level);if(!rows.length)return '';const stat=materialPathProgress(path,filter,level);return `<section class="library-level"><button class="library-level-head" data-level="${level}" aria-expanded="${!collapsed.has(level)}"><span class="library-level-title"><span>Tingkat ${level}</span><strong>${levelName[level]}</strong></span><span class="library-level-summary">${stat.completed} dari ${stat.total} materi selesai pada tingkat ini · ${materialProgressPercent(stat)}% <span aria-hidden="true">${collapsed.has(level)?'⌄':'⌃'}</span></span>${materialProgressMarkup(stat,level)}</button>${collapsed.has(level)?'':`<p class="library-level-description">${level===1?'Mulai dari bentuk dan bunyi yang paling dasar.':level===2?'Gabungkan yang sudah kamu kenal untuk membaca lebih lancar.':'Baca dan pahami materi yang lebih panjang.'}</p><div class="library-timeline">${rows.map((m,i)=>`<div class="library-timeline-row"><span class="library-timeline-track"><span class="library-timeline-node${m.completed_at?' is-complete':nextRecommended&&Number(nextRecommended.id)===Number(m.id)?' is-next':practiced(m)?' is-practiced':''}" aria-hidden="true">${m.completed_at?'✓':practiced(m)?'◉':i+1}</span></span>${card(m)}</div>`).join('')}</div>`}</section>`;}).join('');
    render(`<section class="library-list library-hub">${title('Baca dan temukan','Materi Belajar')}<p>Jelajahi bacaan yang tersedia untuk kelasmu. Pilih tahap yang ingin kamu pelajari.</p>${continueMaterial?`<a class="library-continue" href="#/siswa/materi/${continueMaterial.id}"><span>Terakhir dilatih</span><strong>${esc(continueMaterial.title)}</strong><small>Buka kembali bacaan ini</small></a>`:''}<div class="library-categories" aria-label="Aspek belajar">${categories}</div><form class="library-search">${field('q','Cari bacaan',query,'search','maxlength="150"')}<button class="btn primary library-search-submit" type="submit"><svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" aria-hidden="true"><circle cx="11" cy="11" r="7"/><path d="m16 16 5 5"/></svg>Cari</button>${filter?'<button type="button" class="btn outline" data-clear-category>Semua aspek</button>':''}</form><div class="library-list-heading"><span>${filter?esc(aspect[filter]):'Semua materi'} · ${r.total??r.data.length} hasil${r.data.length?` · Progres ${filter?esc(aspect[filter]):'semua aspek'}: ${progress.completed} dari ${progress.total} selesai`:''}</span><div role="group" aria-label="Tampilan materi"><button data-view="path" aria-pressed="${view==='path'}"><span aria-hidden="true">●─●</span> Jalur</button><button data-view="list" aria-pressed="${view==='list'}"><span aria-hidden="true">☷</span> Daftar</button></div></div>${view==='path'&&path.length&&!nextRecommended?`<p class="library-path-finished">Semua materi tersedia sudah dipelajari. ${link('/siswa/latihan','Coba latihan →','text-btn')}</p>`:''}${groups||empty('Belum ada materi yang sesuai.')}${r.last_page>1?`<div class="row pagination"><button class="btn" data-page="-1" ${page===1?'disabled':''}>Sebelumnya</button><span>Halaman ${page} dari ${r.last_page}</span><button class="btn" data-page="1" ${!r.next_page_url?'disabled':''}>Berikutnya</button></div>`:''}</section>`);
    const redraw=()=>draw().catch(e=>ctx.notice(e.message));
    document.querySelector('.library-search').onsubmit=e=>{e.preventDefault();query=String(new FormData(e.target).get('q')||'').trim();page=1;redraw();};
    document.querySelector('[data-clear-category]')?.addEventListener('click',()=>{filter='';page=1;redraw();});
    document.querySelectorAll('[data-category]').forEach(b=>b.onclick=()=>{filter=filter===b.dataset.category?'':b.dataset.category;page=1;redraw();});
    document.querySelectorAll('[data-view]').forEach(b=>b.onclick=()=>{view=b.dataset.view;localStorage.setItem('bacatepat.material-view',view);redraw();});
    document.querySelectorAll('[data-level]').forEach(b=>b.onclick=()=>{const level=Number(b.dataset.level);if(collapsed.has(level))collapsed.delete(level);else collapsed.add(level);redraw();});
    document.querySelectorAll('[data-page]').forEach(b=>b.onclick=()=>{page+=Number(b.dataset.page);redraw();});
  }await draw();
}

async function materialEditor(ctx,render,id){
  const epoch=ctx.epoch(),m=id?(await ctx.api.get(`guru/materi/${id}`)).data:{},blocks=id?parseBlocks(m):[{jenis:'text',teks:''}];if(!ctx.isCurrent(epoch))return;
  render(`<div class="t-page">${link('/guru/materi','← Materi pembelajaran','text-btn')}${title('Ruang penyusunan materi',id?'Ubah materi':'Materi baru')}<div class="t-form-card">${formHTML(`<h3>Identitas bacaan</h3>${field('judul','Judul',m.title||'','text','required maxlength="150"')}<label>Sampul bacaan<input type="file" data-cover accept="image/png,image/jpeg,image/webp"></label><small data-cover-status>${m.cover_attachment_id?'Sampul tersimpan':'Opsional ? JPG, PNG, atau WebP'}</small>${textarea('deskripsi','Deskripsi singkat',m.description||'','maxlength="2000"')}${textarea('tujuan','Tujuan pembelajaran',m.objectives||'','maxlength="4000"')}<div class="library-form-grid">${select('aspek','Aspek belajar',Object.entries(aspect),m.aspect_code)}${select('tingkat_kesulitan','Tingkat',[[1,'1 · Dasar'],[2,'2 · Berkembang'],[3,'3 · Lanjutan']],m.level||1)}${field('durasi_menit','Perkiraan menit',m.estimated_minutes||'','number','min="1" max="600"')}</div><fieldset><legend>Ketersediaan kelas</legend><p>Tanpa pilihan: tersedia untuk semua kelas Anda.</p>${ctx.data.classes.map(c=>checkbox(`kelas_${c.id}`,c.name,m.kelas?.includes(c.id))).join('')}</fieldset><h3>Isi pembelajaran</h3><p>Susun blok sesuai urutan membaca.</p><div id="material-blocks"></div><div class="row library-add">${select('new_block','Jenis blok',Object.entries(kinds))}<button type="button" class="btn outline" data-add>＋ Tambah blok</button><button type="button" class="btn" data-preview>Pratinjau</button></div>${select('status','Status',[['draft','Draf'],['aktif','Terbitkan'],['arsip','Arsip']],({active:'aktif',archived:'arsip'})[m.status]||'draft')}`,'Simpan materi')}</div></div>`);
  const form=document.querySelector('.t-form-card form'),container=form.querySelector('#material-blocks');
  const sync=()=>{container.querySelectorAll('[data-block]').forEach(box=>{const b=blocks[Number(box.dataset.block)];box.querySelectorAll('[data-key]').forEach(el=>b[el.dataset.key]=el.value);box.querySelectorAll('[data-step]').forEach(row=>{const step=b.steps[Number(row.dataset.step)];step.caption=row.querySelector('[data-caption]').value;step.parts=row.querySelector('[data-parts]').value.split('|').map(s=>s.trim()).filter(Boolean);step.focus=Number(row.querySelector('[data-focus]').value)-1;});});};
  function paint(){container.innerHTML=blocks.map((b,i)=>`<fieldset class="library-editor-block" data-block="${i}"><legend>${i+1}. ${kinds[b.jenis]}</legend>${b.jenis==='text'?`<label>Bacaan<textarea data-key="teks" required maxlength="30000">${esc(b.teks||'')}</textarea></label>`:b.jenis==='animation'?`<label>Jenis animasi<select data-key="animation_type">${Object.entries({huruf:'Huruf',suku_kata:'Suku Kata',kata:'Kata',kalimat:'Kalimat'}).map(([value,label])=>`<option value="${value}" ${b.animation_type===value?'selected':''}>${label}</option>`).join('')}</select></label><p>Pisahkan bagian tulisan dengan tanda |. Pilih nomor bagian yang disorot, mulai dari 1.</p>${(b.steps||[]).map((step,j)=>`<fieldset data-step="${j}"><legend>Langkah ${j+1}</legend><label>Bagian tulisan<input data-parts required value="${esc((step.parts||[]).join(' | '))}"></label><label>Nomor sorotan<input data-focus type="number" min="1" max="12" value="${Number(step.focus||0)+1}"></label><label>Penjelasan<input data-caption required maxlength="300" value="${esc(step.caption||'')}"></label><div class="row"><button type="button" class="btn" data-step-move="${j}" data-block-index="${i}" data-dir="-1" ${j===0?'disabled':''}>↑</button><button type="button" class="btn" data-step-move="${j}" data-block-index="${i}" data-dir="1" ${j===b.steps.length-1?'disabled':''}>↓</button><button type="button" class="btn outline" data-step-remove="${j}" data-block-index="${i}" ${b.steps.length===1?'disabled':''}>Hapus langkah</button></div></fieldset>`).join('')}<button type="button" class="btn outline" data-step-add="${i}" ${(b.steps||[]).length>=12?'disabled':''}>Tambah langkah</button>`:['youtube','video'].includes(b.jenis)?`<label>Tautan HTTPS<input data-key="url" type="url" required value="${esc(b.url||'')}"></label>`:`<label>Unggah ${kinds[b.jenis]}<input type="file" data-upload="${i}" accept="${b.jenis==='image'?'image/png,image/jpeg,image/webp':b.jenis==='pdf'?'application/pdf':'audio/mpeg,audio/mp4,audio/wav'}"></label><small data-upload-status>${b.lampiran_id?'Lampiran tersimpan':'Belum ada lampiran'}</small>`}<label>Keterangan<input data-key="keterangan" maxlength="1000" value="${esc(b.keterangan||'')}"></label><div class="library-form-grid"><label>Sumber<input data-key="sumber" maxlength="1000" value="${esc(b.sumber||'')}"></label><label>Atribusi / pemilik karya<input data-key="atribusi" maxlength="1000" value="${esc(b.atribusi||'')}"></label></div><div class="row"><button type="button" class="btn" data-move="${i}" data-dir="-1" ${i===0?'disabled':''}>↑ Naik</button><button type="button" class="btn" data-move="${i}" data-dir="1" ${i===blocks.length-1?'disabled':''}>↓ Turun</button><button type="button" class="text-btn danger" data-remove="${i}" ${blocks.length===1?'disabled':''}>Hapus blok</button></div></fieldset>`).join('');}
  function injectAnimationFields(){container.querySelectorAll('[data-block]').forEach(box=>{const b=blocks[Number(box.dataset.block)];if(b.jenis!=='animation')return;box.querySelectorAll('[data-step]').forEach(row=>{if(row.querySelector('[data-animation-assets]'))return;const step=b.steps[Number(row.dataset.step)];row.insertAdjacentHTML('beforeend',`<div data-animation-assets><label>Ilustrasi<select data-illustration><option value="">Tanpa ilustrasi</option>${['apel','buku','ikan','bola','pensil','sapu','mata','pintu'].map(word=>`<option value="${word}" ${step.illustration===word?'selected':''}>${word}</option>`).join('')}</select></label><label>Audio Sofia terverifikasi<select data-audio-path><option value="">Tanpa narasi</option>${['letters','words'].flatMap(kind=>[...'abcdefghijklmnopqrstuvwxyz'].map(letter=>{const path=`assets/audio/alphabet/${kind}/${letter}.mp3`;return `<option value="${path}" ${step.audio_path===path?'selected':''}>${kind==='letters'?'Huruf':'Kata'} ${letter.toUpperCase()}</option>`;})).join('')}</select></label></div>`);});});}
  let cover=m.cover_attachment_id||null;
  container.addEventListener('change',e=>{const row=e.target.closest('[data-step]'),box=e.target.closest('[data-block]');if(!row||!box)return;const step=blocks[Number(box.dataset.block)].steps[Number(row.dataset.step)];if(e.target.matches('[data-illustration]'))step.illustration=e.target.value||null;if(e.target.matches('[data-audio-path]'))step.audio_path=e.target.value||null;});
  container.addEventListener('click',()=>queueMicrotask(injectAnimationFields));
  form.querySelector('[data-cover]').onchange=async e=>{const file=e.target.files[0];if(!file)return;const data=new FormData();data.append('file',file);const b=form.querySelector('[type=submit]');b.disabled=true;try{cover=(await ctx.api.post('guru/lampiran',data)).data.id;form.querySelector('[data-cover-status]').textContent='Sampul tersimpan';}catch(err){form.querySelector('[data-cover-status]').textContent=err.message;}finally{b.disabled=false;}};
  paint();container.onclick=e=>{const move=e.target.closest('[data-move]'),remove=e.target.closest('[data-remove]'),stepButton=e.target.closest('[data-step-add],[data-step-remove],[data-step-move]');if(!move&&!remove&&!stepButton)return;sync();if(stepButton){const b=blocks[Number(stepButton.dataset.blockIndex??stepButton.dataset.stepAdd)];if(stepButton.hasAttribute('data-step-add'))b.steps.push({parts:['ba','ju'],focus:0,caption:'Baca bagian yang disorot.'});else if(stepButton.hasAttribute('data-step-remove'))b.steps.splice(Number(stepButton.dataset.stepRemove),1);else{const a=Number(stepButton.dataset.stepMove),z=a+Number(stepButton.dataset.dir);[b.steps[a],b.steps[z]]=[b.steps[z],b.steps[a]];}}else if(move){const a=Number(move.dataset.move),b=a+Number(move.dataset.dir);[blocks[a],blocks[b]]=[blocks[b],blocks[a]];}else blocks.splice(Number(remove.dataset.remove),1);paint();};
  let uploading=0;
  container.onchange=async e=>{if(!e.target.matches('[data-upload]'))return;const file=e.target.files[0];if(!file)return;const status=e.target.parentElement.nextElementSibling,b=blocks[Number(e.target.dataset.upload)],data=new FormData();data.append('file',file);e.target.disabled=true;uploading++;form.querySelector('[type=submit]').disabled=true;status.textContent='Mengunggah…';try{b.lampiran_id=(await ctx.api.post('guru/lampiran',data)).data.id;status.textContent='Lampiran tersimpan';}catch(err){status.textContent=err.message;}finally{e.target.disabled=false;uploading--;form.querySelector('[type=submit]').disabled=uploading>0;}};
  form.querySelector('[data-add]').onclick=()=>{sync();if(blocks.length>=50)return;const kind=form.elements.new_block.value;blocks.push(kind==='animation'?{jenis:kind,animation_type:form.elements.aspek.value,steps:[{parts:['ba','ju'],focus:0,caption:'Baca bagian yang disorot.'}]}:{jenis:kind});paint();};
  form.querySelector('[data-add]').addEventListener('click',()=>queueMicrotask(injectAnimationFields));
  injectAnimationFields();
  form.querySelector('[data-preview]').onclick=()=>{sync();const draft={title:form.elements.judul.value,description:form.elements.deskripsi.value,objectives:form.elements.tujuan.value,aspect_code:form.elements.aspek.value,level:form.elements.tingkat_kesulitan.value,estimated_minutes:form.elements.durasi_menit.value};ctx.modal('Pratinjau bacaan',`<div class="library-reader">${materialIntroduction(draft)}${cover?materialBlocks([{jenis:'image',lampiran_id:cover,keterangan:'Sampul bacaan'}]):''}<div class="library-reading" data-aspect="${esc(draft.aspect_code)}">${materialBlocks(blocks,draft.aspect_code)}</div>${sourceSection(blocks)}</div>`);const dialog=document.querySelector('#dialog');bindMaterialChecks(dialog);bindMaterialAnimations(dialog,blocks,ctx);hydrateMaterialMedia(dialog,ctx).catch(e=>ctx.notice(e.message));};
  bindForm(form,async data=>{sync();const payload={...data,sampul_id:cover,blok:blocks,tingkat_kesulitan:Number(data.tingkat_kesulitan),durasi_menit:data.durasi_menit?Number(data.durasi_menit):null,kelas:ctx.data.classes.filter(c=>data[`kelas_${c.id}`]).map(c=>c.id)};delete payload.new_block;await ctx.api.request(`guru/materi${id?`/${id}`:''}`,{method:id?'PUT':'POST',data:payload});},{after:()=>{ctx.notice('Materi tersimpan.');ctx.navigate('/guru/materi');},buttonText:'Simpan materi'});
}
