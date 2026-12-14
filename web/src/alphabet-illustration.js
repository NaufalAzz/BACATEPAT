import {escape as esc} from './ui.js';

const art={
  b:['Buku','pages','<path class="art-fill" d="M10 25Q30 17 50 30q20-13 40-5v51q-20-7-40 6-20-13-40-6z"/><path class="art-line" d="M50 30v52M10 25q20-7 40 5 20-12 40-5M18 37q13-3 24 3m-24 8q13-3 24 3m16-11q11-6 23-4m-23 16q11-6 23-4"/>'],
  c:['Cicak','tail','<path class="art-fill" d="M26 47q16-18 35-7 8 5 6 15-4 14-22 12l-15 15-5-5 12-19z"/><circle class="art-ink" cx="59" cy="43" r="2.5"/><path class="art-line" d="m43 43-14-12-7 3m24 24-13 15-9-2m39-16 13 13 8-3M38 57l-15-2-7 8M24 77Q8 83 13 92"/>'],
  d:['Dadu','roll','<rect class="art-fill" x="19" y="18" width="62" height="62" rx="13"/><circle class="art-ink" cx="34" cy="34" r="4"/><circle class="art-ink" cx="66" cy="34" r="4"/><circle class="art-ink" cx="50" cy="50" r="4"/><circle class="art-ink" cx="34" cy="66" r="4"/><circle class="art-ink" cx="66" cy="66" r="4"/>'],
  e:['Ember','swing','<path class="art-fill" d="M21 37h58l-8 43q-21 8-42 0z"/><path class="art-line" d="M28 37c0-37 44-37 44 0M21 37h58m-42 10v24"/>'],
  f:['Foto','tilt','<rect class="art-fill" x="15" y="21" width="70" height="58" rx="6"/><circle class="art-accent" cx="65" cy="37" r="7"/><path class="art-line" d="M20 68 40 48l13 12 9-8 18 16"/>'],
  g:['Gajah','step','<path class="art-fill" d="M24 38q4-21 30-19 24 1 25 24v25H28V54q-8-1-8-10z"/><path class="art-fill" d="M74 39q12 1 11 15l-2 19q-1 9-11 7"/><circle class="art-ink" cx="67" cy="33" r="2.5"/><path class="art-line" d="M35 40q-2 18 11 18 11-2 10-16M36 67v13m28-13v13"/>'],
  h:['Hujan','rain','<path class="art-fill" d="M26 60q-15 0-15-13 0-10 10-13 3-17 20-17 15 0 20 13 18-2 25 12 5 13-9 18z"/><path class="art-line art-detail" d="m27 67-4 11m25-11-4 11m25-11-4 11"/>'],
  i:['Ikan','swim','<path class="art-fill" d="M17 50q17-24 44-19 16 4 23 19-7 15-23 19-27 5-44-19z"/><path class="art-accent" d="m17 50-12-15v30z"/><circle class="art-ink" cx="66" cy="45" r="2.5"/><path class="art-line" d="M39 51q8-10 17-13m-17 13q8 10 17 13"/>'],
  j:['Jeruk','fruit','<circle class="art-fill" cx="50" cy="54" r="31"/><path class="art-accent art-detail" d="M50 24q4-17 25-14-6 16-25 14z"/><path class="art-line" d="M50 23v-9m-12 57q10 8 23 1"/>'],
  k:['Kucing','creature','<path class="art-fill" d="M24 35 20 14l20 12q10-3 20 0l20-12-4 21q10 13 2 28-9 16-28 16T22 63q-8-15 2-28z"/><circle class="art-ink" cx="39" cy="48" r="3"/><circle class="art-ink" cx="61" cy="48" r="3"/><path class="art-line" d="m47 59 3 3 3-3m-3 3v5m-29-12 16 2m42-2-16 2"/>'],
  l:['Lampu','glow','<path class="art-fill" d="M50 15q-25 0-25 25 0 14 15 24v9h20v-9q15-10 15-24 0-25-25-25z"/><path class="art-line" d="M40 73h20m-18 8h16m-8-30V36m-7 7 7 8 7-8"/><path class="art-accent art-detail" d="M50 3v6M10 40h7m66 0h7M20 13l6 6m54-6-6 6"/>'],
  m:['Mangga','fruit','<path class="art-fill" d="M56 27q27 2 28 30Q82 86 51 85 17 85 17 53q1-26 39-26z"/><path class="art-accent art-detail" d="M54 28Q56 12 76 13q-6 14-22 15z"/><path class="art-line" d="M54 28q-5-9-3-16"/>'],
  n:['Nanas','fruit','<path class="art-accent art-detail" d="M50 28 32 9l17 8-1-15 7 16 15-8-10 19"/><path class="art-fill" d="M26 30q24-9 48 0v27q-4 29-24 32-20-3-24-32z"/><path class="art-line" d="m28 38 41 35m-42-17 29 25m16-43L31 73m42-18L44 82"/>'],
  o:['Obat','tilt','<rect class="art-fill" x="16" y="35" width="68" height="29" rx="14.5" transform="rotate(-32 50 50)"/><path class="art-line" d="m40 67 20-34"/><path class="art-accent" d="M47 57 33 66"/>'],
  p:['Pisang','swing','<path class="art-fill" d="M23 23q11 43 57 36Q60 87 40 74 17 60 23 23z"/><path class="art-line" d="M23 23q17 39 57 36M22 22l-5-5m63 42 5 1"/>'],
  q:['Qari','pages','<circle class="art-fill" cx="50" cy="27" r="12"/><path class="art-fill" d="M25 77q0-31 25-31t25 31z"/><path class="art-accent" d="M20 61q15-5 30 6 15-11 30-6v23q-15-5-30 6-15-11-30-6z"/><path class="art-line" d="M50 67v23"/>'],
  r:['Roti','tilt','<path class="art-fill" d="M19 45q-5-23 13-29 10-3 18 4 8-7 18-4 18 6 13 29v34H19z"/><path class="art-accent" d="M29 44q1-14 12-14m18 0q11 0 12 14"/><path class="art-line" d="M19 45h62M31 55v16m38-16v16"/>'],
  s:['Sapi','step','<path class="art-fill" d="M19 36q29-10 55 0v34H19z"/><path class="art-fill" d="M70 30q3-10 14-10l9 13-6 25-17 2z"/><path class="art-line" d="M25 70v14m39-14v14m26-38 7 8m-78-4Q8 62 7 48"/><circle class="art-ink" cx="80" cy="38" r="2.5"/><path class="art-accent" d="M33 40q15-8 20 6l-5 11q-18 1-15-17z"/>'],
  t:['Topi','tilt','<path class="art-fill" d="M25 64 35 29q15-12 30 0l10 35z"/><path class="art-accent" d="M12 65q38 13 76 0v10q-38 13-76 0z"/><path class="art-line" d="M25 64h50"/>'],
  u:['Ular','swim','<path class="art-line" d="M15 70q15-31 33-16 18 15 30-5 8-15-8-20-12-4-14 6"/><path class="art-fill" d="M55 34q0-15 15-15 15 0 17 13-3 12-17 13-13 0-15-11z"/><circle class="art-ink" cx="75" cy="29" r="2.5"/><path class="art-accent art-detail" d="m84 39 11 3-11 3"/>'],
  v:['Vas','swing','<path class="art-fill" d="M30 22h40q-11 23 0 36 0 23-20 25-20-2-20-25 11-13 0-36z"/><path class="art-line" d="M30 22h40M36 51q14 11 28 0"/>'],
  w:['Wortel','fruit','<path class="art-accent art-detail" d="M49 30q-18-7-18-22 15 2 20 19Q51 9 66 7q0 15-15 23"/><path class="art-fill" d="M24 31q26-12 52 0L50 90z"/><path class="art-line" d="m33 44 15 4m11 6 10-3m-23 13 9 3"/>'],
  x:['Xilofon','music','<path class="art-line" d="m25 22 56 52M76 22 20 74"/><rect class="art-fill" x="15" y="30" width="70" height="10" rx="4"/><rect class="art-accent" x="22" y="44" width="56" height="10" rx="4"/><rect class="art-fill" x="29" y="58" width="42" height="10" rx="4"/>'],
  y:['Yoyo','roll','<circle class="art-fill" cx="48" cy="59" r="27"/><circle class="art-accent" cx="48" cy="59" r="13"/><path class="art-line" d="M49 31q-2-20 16-23t15 15"/><circle class="art-ink" cx="48" cy="59" r="4"/>'],
  z:['Zebra','step','<path class="art-fill" d="M19 37q19-13 46-6l16 12v22H19z"/><path class="art-fill" d="M72 33q-2-16 9-16l9 15v24H74z"/><path class="art-line" d="m30 37 9 28m5-31 10 31m6-32 7 32M28 65v19m35-19v19m-44-44-8 20m71-17 7 8"/><circle class="art-ink" cx="83" cy="36" r="2"/>']
};

export const alphabetIllustrationWords=Object.freeze({a:'Apel',...Object.fromEntries(Object.entries(art).map(([letter,[word]])=>[letter,word]))});

export function alphabetVisualState(audio,letter){
  const active=audio.state==='playing';
  return {letter:active&&audio.key===`letters:${letter}`,word:active&&audio.key===`words:${letter}`};
}

export function alphabetIllustration(letter,word){
  if(letter==='a')return '<img class="alphabet-object-art alphabet-apple" src="/assets/images/reference/apple.png" alt="Apel">';
  const entry=art[letter];
  if(!entry||entry[0]!==word)return `<div class="word-art" aria-hidden="true">${esc(letter.toUpperCase()+letter)}</div>`;
  return `<svg class="alphabet-object-art motion-${entry[1]}" viewBox="0 0 100 100" aria-hidden="true" focusable="false"><g class="art-move">${entry[2]}</g></svg>`;
}
