import {escape as esc,fullHeader,link} from './ui.js';
import {soundEffects} from './sound-runtime.js';

const art={
  excellent:'<svg viewBox="0 0 180 170" aria-hidden="true"><path class="art-page" d="M39 53c18-5 35-2 51 8 16-10 33-13 51-8v82c-17-5-35-2-51 8-16-10-34-13-51-8Z"/><path class="art-line" d="M90 61v82M50 71c10-2 19-1 28 3m-28 11c10-2 19-1 28 3m24-14c9-4 18-5 28-3m-28 17c9-4 18-5 28-3"/><path class="art-accent" d="m90 12 6 14 15 1-11 10 3 15-13-8-13 8 3-15-11-10 15-1Z"/><circle class="art-dot" cx="29" cy="29" r="4"/><circle class="art-dot" cx="151" cy="29" r="4"/><path class="art-line" d="m25 100-10 7m140-7 10 7"/></svg>',
  moderate:'<svg viewBox="0 0 180 170" aria-hidden="true"><path class="art-page" d="M24 111c30 2 42-31 67-31 19 0 29 14 54-10"/><path class="art-line" d="m133 70 12 0 0 12"/><rect class="art-tile" x="25" y="42" width="45" height="45" rx="12"/><text x="47" y="73" text-anchor="middle">ba</text><rect class="art-tile secondary" x="108" y="105" width="45" height="45" rx="12"/><text x="130" y="136" text-anchor="middle">ca</text><circle class="art-dot" cx="29" cy="132" r="4"/><circle class="art-dot" cx="152" cy="35" r="4"/></svg>',
  needs:'<svg viewBox="0 0 180 170" aria-hidden="true"><path class="art-page" d="M29 55c21-7 42-3 61 9 19-12 40-16 61-9v82c-21-7-42-3-61 9-19-12-40-16-61-9Z"/><path class="art-line" d="M90 64v82M40 76c11-2 22-1 33 4m-33 13c11-2 22-1 33 4m34-17c11-5 22-6 33-4m-33 21c11-5 22-6 33-4"/><path class="art-pencil" d="m107 27 10-10 27 27-10 10-28 7Z"/><path class="art-line" d="m107 27 27 27m-28 7 7-20"/><circle class="art-dot" cx="40" cy="25" r="5"/></svg>',
  pending:'<svg viewBox="0 0 180 170" aria-hidden="true"><rect class="art-page" x="33" y="45" width="114" height="100" rx="18"/><path class="art-line" d="M55 76h31m-31 18h25m-25 18h22"/><circle class="art-clock" cx="115" cy="91" r="31"/><path class="art-line" d="M115 69v23l14 9"/><path class="art-accent" d="M81 23h68"/><circle class="art-dot" cx="42" cy="28" r="4"/></svg>',
  unavailable:'<svg viewBox="0 0 180 170" aria-hidden="true"><path class="art-page" d="M37 51c18-5 36-2 53 8 17-10 35-13 53-8v83c-18-5-36-2-53 8-17-10-35-13-53-8Z"/><path class="art-line" d="M90 59v83m-38-63h25m26 0h25m-76 17h25m26 0h25"/><circle class="art-clock" cx="140" cy="31" r="17"/><path class="art-line" d="M140 21v11h8"/></svg>'
};

const copy={
  excellent:{eyebrow:'HEBAT, TERUS MEMBACA',title:'Kamu membaca dengan sangat baik!',description:'Kerja kerasmu terlihat. Pertahankan rasa ingin tahumu saat belajar bacaan berikutnya.',heading:'Langkah selanjutnya',tip:'Coba materi berikutnya agar kemampuan membacamu terus berkembang.'},
  moderate:{eyebrow:'MAKIN TERAMPIL',title:'Sudah bagus, ayo lanjut berlatih.',description:'Kamu sudah memahami banyak bagian. Ulangi bagian yang terasa sulit dengan tenang.',heading:'Sedikit lagi',tip:'Baca kembali contoh pada materi, lalu coba latihan sekali lagi.'},
  needs:{eyebrow:'BELAJAR BERTAHAP',title:'Yuk, baca lagi bersama-sama.',description:'Belajar membaca memang perlu latihan. Mulai dari contoh pada materi, lalu coba lagi saat siap.',heading:'Ayo coba langkah kecil',tip:'Perhatikan bunyi dan bentuk pada contoh materi sebelum mengulang latihan.'},
  pending:{eyebrow:'MENUNGGU GURU',title:'Bacaanmu sudah terkirim.',description:'Guru akan mendengarkan dan memberi catatan. Sambil menunggu, kamu bisa terus membaca.',heading:'Penilaian sedang diproses',tip:'Hasil dan saran guru akan muncul setelah penilaian selesai.'},
  unavailable:{eyebrow:'LATIHAN TERSIMPAN',title:'Terima kasih sudah berlatih.',description:'Hasil akhir belum tersedia. Kamu tetap bisa melihat riwayat belajarmu.',heading:'Hasil belum tersedia',tip:'Periksa kembali kemajuan atau hubungi guru jika hasil belum muncul.'}
};

export function resultState(result){if(result?.status==='waiting_teacher')return 'pending';const raw=result?.skor;if(raw===null||raw===undefined||raw==='')return 'unavailable';const score=Number(raw);if(!Number.isFinite(score)||score<0||score>100)return 'unavailable';return score>=80?'excellent':score>=60?'moderate':'needs';}

export function resultCounts(result,questions,graded){if(resultState(result)==='pending'||!Array.isArray(questions)||!questions.length)return null;const count=questions.length;const explicit=Number(result?.correct_count);if(result?.correct_count!==undefined&&Number.isInteger(explicit)&&explicit>=0&&explicit<=count){const wrong=result?.incorrect_count===undefined?count-explicit:Number(result.incorrect_count);if(Number.isInteger(wrong)&&wrong>=0&&wrong<=count&&explicit+wrong===count)return {correct:explicit,incorrect:wrong};}
  if(!graded||questions.some(q=>typeof graded.get(q.soal_id)!=='boolean'))return null;const correct=questions.filter(q=>graded.get(q.soal_id)).length;return {correct,incorrect:count-correct};}

function aspectScores(value){if(!value||typeof value!=='object'||Array.isArray(value))return '';const labels={huruf:'Huruf',suku_kata:'Suku Kata',kata:'Kata',kalimat:'Kalimat'};const rows=Object.entries(value).filter(([key,score])=>labels[key]&&score!==null&&score!==''&&Number.isFinite(Number(score))&&Number(score)>=0&&Number(score)<=100);return rows.length?`<div class="result-aspects"><strong>Nilai per aspek</strong><ul>${rows.map(([key,score])=>`<li><span>${labels[key]}</span><b>${Number(score).toLocaleString('id-ID',{maximumFractionDigits:2})}%</b></li>`).join('')}</ul></div>`:'';}

function scoreRing(value){return `<svg class="completion-score-ring" viewBox="0 0 120 120" aria-hidden="true"><circle class="completion-score-track" cx="60" cy="60" r="51"/><circle class="completion-score-fill" cx="60" cy="60" r="51" pathLength="100" stroke-dasharray="${Number(value)} 100"/></svg>`;}

export function exerciseResultHTML({result,questions=[],graded=new Map(),kind='latihan',material=null,canRetry=false}){const state=resultState(result),content=copy[state],numeric=state!=='pending'&&state!=='unavailable',score=numeric?Number(result.skor).toLocaleString('id-ID',{maximumFractionDigits:2}):null,counts=resultCounts(result,questions,graded),pendingCount=questions.filter(q=>q.tipe==='essay'||q.tipe==='oral_reading').length,materialPath=material?`/siswa/materi/${material.id}`:'/siswa/materi',retryAllowed=canRetry&&kind==='latihan'&&material?.status==='active';let primary,secondary;
  if(state==='excellent'){primary=link('/siswa/kemajuan','Lihat kemajuan belajar','btn primary');secondary=link('/siswa/beranda','Kembali ke beranda','btn outline');}
  else if(state==='pending'){primary=link('/siswa/riwayat','Lihat status penilaian','btn primary');secondary=link('/siswa/beranda','Kembali ke beranda','btn outline');}
  else if(state==='moderate'||state==='needs'){primary=retryAllowed?`<button type="button" class="btn primary" data-action="result-retry">${state==='moderate'?'Coba lagi':'Ulangi latihan'}</button>`:link(materialPath,'Pelajari kembali materi','btn primary');secondary=link(state==='needs'?materialPath:'/siswa/kemajuan',state==='needs'?(retryAllowed?'Pelajari kembali materi':'Lihat kemajuan belajar'):'Lihat kemajuan belajar','btn outline');}
  else{primary=link('/siswa/riwayat','Lihat riwayat belajar','btn primary');secondary=link('/siswa/beranda','Kembali ke beranda','btn outline');}
  return `<main id="main" class="fullpage exercise-complete result-${state}"><div class="exercise-complete-inner">${fullHeader('/siswa/beranda',kind==='diagnostik'?'Tes selesai':'Latihan selesai')}<section class="completion-hero"><div class="completion-art" aria-hidden="true">${art[state]}</div><div class="completion-copy"><p class="eyebrow">${content.eyebrow}</p><h1>${content.title}</h1><p>${content.description}</p></div></section><section class="completion-result" aria-label="Hasil ${kind==='diagnostik'?'tes':'latihan'}"><div class="completion-score ${numeric?'has-ring':'unavailable'}">${numeric?scoreRing(result.skor):''}<strong>${numeric?`${score}<small>%</small>`:'—'}</strong><span>${numeric?'Nilai akhir':'Nilai belum tersedia'}</span></div><div class="completion-result-copy"><p class="eyebrow">${state==='pending'?'SEDANG DINILAI':'HASIL BELAJAR'}</p><h2>${content.heading}</h2><p>${content.tip}</p>${counts?`<div class="result-counts"><span><b>${counts.correct}</b> jawaban tepat</span><span><b>${counts.incorrect}</b> jawaban belum tepat</span></div>`:state==='pending'?`<p class="result-count-note">${pendingCount?`${pendingCount} bacaan atau jawaban menunggu penilaian guru.`:'Menunggu penilaian guru.'}</p>`:'<p class="result-count-note">Rincian jawaban belum tersedia untuk ditampilkan.</p>'}${aspectScores(result?.skor)}</div></section><div class="completion-actions">${primary}${secondary}</div><p class="result-action-error" role="status"></p></div></main>`;}

export function resultSound(state){return {excellent:'exercise',moderate:'save',needs:'notification',pending:'notification'}[state]||null;}

export async function finishExercise(app,ctx,{ref,snapshot,graded,storage=globalThis.sessionStorage,effects=soundEffects}){
  const endpoint=ref.kind==='latihan'?`siswa/latihan/${ref.id}/selesai`:`siswa/diagnostik/hasil/${ref.id}/selesai`;
  const result=(await ctx.api.post(endpoint)).data;
  ctx.mic.cancel();
  storage.removeItem('bacatepat.attempt');
  const material=ctx.data?.materials?.find(item=>Number(item.id)===Number(ref.materialId));
  const canRetry=ref.kind==='latihan'&&!!material&&material.status==='active'&&result.status!=='waiting_teacher';
  const resultKey=`bacatepat.result-feedback:${ref.kind}:${ref.id}`;
  const freshResult=storage.getItem(resultKey)!=='shown'&&storage.getItem('bacatepat.last-result-sound')!==`${ref.kind}:${ref.id}`;
  app.innerHTML=exerciseResultHTML({result,questions:snapshot.soal,graded,kind:ref.kind,material,canRetry});
  if(freshResult&&resultState(result)!=='unavailable')app.querySelector('.exercise-complete')?.classList.add('motion-new-result');
  if(freshResult){
    storage.setItem(resultKey,'shown');
    const cue=resultSound(resultState(result));
    if(cue){effects.stop();effects.event(cue);}
  }
  app.querySelector('[data-action=result-retry]')?.addEventListener('click',async event=>{
    const control=event.currentTarget;
    control.disabled=true;
    try{
      const started=await retryExercise(ctx.api,material,!!ref.readingOnly);
      storage.setItem('bacatepat.attempt',JSON.stringify(started));
      ctx.navigate('/siswa/kerjakan');
    }catch(error){
      app.querySelector('.result-action-error').textContent=error.message||'Latihan belum dapat diulang.';
      control.disabled=false;
    }
  });
  return result;
}

export async function retryExercise(api,material,readingOnly=false){const id=Number(material?.id);if(material?.status!=='active'||!Number.isInteger(id)||id<=0)throw Error('Latihan ini belum dapat diulang.');const response=await api.post('siswa/latihan/mulai',{materi_id:id,...(readingOnly?{jenis_soal:'baca_lisan'}:{})});if(!response?.data?.hasil_id)throw Error('Sesi latihan baru belum tersedia.');return {id:response.data.hasil_id,kind:'latihan',readingOnly,materialId:id};}
