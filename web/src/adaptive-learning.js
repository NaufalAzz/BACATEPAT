import {escape as esc,aspect,link} from './ui.js';

const labels={belum_dinilai:'Belum dinilai',data_belum_cukup:'Data belum cukup',menunggu_penilaian:'Menunggu penilaian',perlu_pendampingan:'Perlu pendampingan',perlu_latihan:'Perlu latihan',sedang_berkembang:'Sedang berkembang',sudah_baik:'Sudah baik',sangat_baik:'Sangat baik'};

export function adaptiveStudentHTML(data,compact=false){
  if(!data)return '';
  const r=data.recommendation,focus=aspect[data.focus]||'Membaca';
  const strengths=Object.entries(data.aspects||{}).filter(([,item])=>item.sufficient&&item.guidance_score>=80).map(([code])=>aspect[code]||code);
  const scores=Object.entries(data.aspects||{}).map(([code,item])=>`<li><span>${esc(aspect[code]||code)}</span><strong>${item.sufficient?`${esc(item.guidance_score)}%`:(item.pending?'Menunggu penilaian':item.evidence_count?'Perlu hasil lain':'Belum dinilai')}</strong></li>`).join('');
  return `<section class="adaptive-panel${compact?' is-compact':''}" aria-label="Panduan belajar pribadi"><div><p class="eyebrow">LANGKAH BELAJARMU</p><h2>${r?esc(r.title):'Pilih bacaan untuk mulai belajar'}</h2><p>${r?esc(r.reason):'Belum ada materi yang tersedia untuk kelasmu.'}</p><small>Fokus: ${esc(focus)} · ${esc(data.evidence_note||'')}</small>${strengths.length?`<small>Yang sudah baik: ${esc(strengths.join(', '))}.</small>`:''}${r?`<div class="adaptive-actions">${link(`/siswa/materi/${r.material_id}`,'Buka materi →','btn primary')}${r.practice_available?link(`/siswa/materi/${r.material_id}?latihan=1`,'Coba latihan','btn outline'):''}</div>`:''}</div>${!compact?`<ul aria-label="Empat aspek membaca">${scores}</ul>`:''}</section>`;
}

export function adaptiveTeacherHTML(data){
  if(!data)return '';
  const r=data.recommendation;
  return `<section class="adaptive-panel teacher-adaptive" aria-label="Panduan belajar siswa"><div><p class="eyebrow">PANDUAN BELAJAR</p><h2>${r?esc(r.title):'Belum ada materi yang sesuai'}</h2><p>${r?esc(r.reason):esc(data.evidence_note||'Belum ada cukup data.')}</p><small>${r?.source==='teacher'?'Pilihan Guru':'Saran berdasarkan hasil belajar yang sudah dinilai'} · Fokus ${esc(aspect[data.focus]||'membaca')}</small><small>${esc(data.pattern_note||'')}</small></div><ul>${Object.entries(data.aspects||{}).map(([code,item])=>`<li><span>${esc(aspect[code]||code)}</span><strong>${esc(labels[item.status]||item.status)} · ${item.evidence_count} hasil</strong><small>${esc((item.sources||[]).map(source=>({diagnostic:'Diagnostik',practice:'Latihan',audio_evaluation:'Penilaian guru'}[source]||source)).join(', ')||'Belum ada penilaian')}</small></li>`).join('')}</ul></section>`;
}

export function adaptiveMistakeHTML(data){
  const review=data?.mistake_review;
  if(!review)return '';
  const items=(review.items||[]).map(item=>{
    const id=Number(item.material_id),title=item.label||aspect[item.aspect]||'Membaca';
    return `<li><div><strong>${esc(title)}</strong><small>${esc(aspect[item.aspect]||item.aspect)} · ${Number(item.count)||0} jawaban untuk diulas</small></div><div class="adaptive-review-actions">${Number.isSafeInteger(id)&&id>0?link(`/siswa/materi/${id}`,'Pelajari lagi','text-btn'):''}${item.practice_available&&Number.isSafeInteger(id)&&id>0?link(`/siswa/materi/${id}?latihan=1`,'Coba latihan','text-btn'):''}</div></li>`;
  }).join('');
  return `<section class="adaptive-review" aria-label="Ulasan latihan"><div class="row between"><div><p class="eyebrow">LATIHAN TERAKHIR</p><h2>Ayo Belajar Lagi</h2></div><span aria-hidden="true">↗</span></div>${items?`<p>Bagian ini diambil dari jawaban yang sudah dinilai. Pilih bacaan untuk mencoba lagi.</p><ul>${items}</ul>`:`<p>${review.pending?'Penilaian masih ditunggu. Setelah hasil tersedia, bagian yang perlu diulas akan muncul di sini.':'Belum ada jawaban yang perlu diulas. Terus belajar dengan nyaman.'}</p>`}</section>`;
}
