import {soundEffects} from './sound-runtime.js';
export const escape = v => String(v??'').replace(/[&<>"']/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c]));
export const img=(name,cls='icon',alt='')=>name==='brand-student'||name==='brand-teacher'?`<span class="brand-picture ${cls}"><img class="brand-light" src="/assets/images/reference/${name}.png" alt="${escape(alt)}"><img class="brand-dark" src="/assets/images/reference/${name}-dark.png" alt="${escape(alt)}"></span>`:`<img class="${cls}" src="/assets/images/reference/${name}.png" alt="${escape(alt)}">`;
export const arrow='<svg class="arrow" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M4 12h16m-6-6 6 6-6 6"/></svg>';
export const speaker='<svg class="speaker" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M11 5 6 9H2v6h4l5 4Z"/><path d="M15 8a6 6 0 0 1 0 8M18 4a11 11 0 0 1 0 16"/></svg>';
export const link=(route,label,cls='btn')=>`<a class="${cls}" href="#${escape(route)}">${label}</a>`;
export const title=(small,big)=>`<header class="page-title"><p class="eyebrow">${escape(small)}</p><h2>${escape(big)}</h2></header>`;
const emptyArt={
  book:'<path d="M12 6c-2-2-5-3-9-2v15c4-1 7 0 9 2 2-2 5-3 9-2V4c-4-1-7 0-9 2ZM12 6v15"/>',
  search:'<circle cx="10.5" cy="10.5" r="6.5"/><path d="m16 16 5 5M8 10.5h5"/>',
  history:'<circle cx="12" cy="12" r="9"/><path d="M12 7v5l3 2M3 8V3h5"/>',
  assignment:'<rect x="5" y="4" width="14" height="17" rx="2"/><path d="M9 4V2h6v2M8 10h8m-8 4h5"/>',
  assessment:'<rect x="3" y="3" width="18" height="18" rx="3"/><path d="M7 12h3l2-3 2 6 2-3h1"/>'
};
export const empty=(message='Belum ada data untuk ditampilkan.',kind='book')=>`<div class="empty"><span class="empty-art" aria-hidden="true"><svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round">${emptyArt[kind]||emptyArt.book}</svg></span><span>${escape(message)}</span></div>`;
const validationLabel={judul:'Judul',nama_kelas:'Nama kelas',tahun_ajaran:'Tahun ajaran',nama:'Nama',username:'Nama pengguna',password:'Kata sandi',kelas_id:'Kelas',nama_wali:'Nama wali',pertanyaan:'Pertanyaan',opsi_jawaban:'Pilihan jawaban',kunci_jawaban:'Kunci jawaban',teks_target:'Target bacaan',durasi_menit:'Durasi',file:'Berkas',soal:'Soal',komentar:'Catatan',saran:'Saran'};
const validationHint=value=>{const text=Array.isArray(value)?value.join(' '):String(value??'');if(/required|wajib/i.test(text))return 'Wajib diisi.';if(/unique|taken|sudah digunakan/i.test(text))return 'Sudah digunakan. Pilih nilai lain.';if(/file|mime|extension|berkas/i.test(text))return 'Periksa jenis atau ukuran berkas.';return 'Periksa kembali nilai isian ini.';};
export const errorHTML=e=>`<div class="error" role="alert">${escape(e.message||e)}${e.errors?Object.entries(e.errors).map(([k,v])=>`<p>${escape(validationLabel[k.split('.')[0]]||'Isian formulir')}: ${escape(validationHint(v))}</p>`).join(''):''}</div>`;
export const field=(name,label,value='',type='text',extra='')=>`<div class="field"><label>${escape(label)}<input name="${name}" type="${type}" value="${escape(value)}" ${extra}></label></div>`;
export const textarea=(name,label,value='',extra='')=>`<div class="field"><label>${escape(label)}<textarea name="${name}" ${extra}>${escape(value)}</textarea></label></div>`;
export const select=(name,label,options,value='')=>`<div class="field"><label>${escape(label)}<select name="${name}">${options.map(([id,text])=>`<option value="${escape(id)}" ${String(value)===String(id)?'selected':''}>${escape(text)}</option>`).join('')}</select></label></div>`;
export const checkbox=(name,label,checked=false)=>`<div class="field"><label><input type="checkbox" name="${name}" ${checked?'checked':''}>${escape(label)}</label></div>`;
export const button=(action,text,cls='btn',extra='')=>`<button class="${cls}" data-action="${action}" ${extra}>${text}</button>`;
export const progress=(value,label='Kemajuan')=>`<progress value="${Math.max(0,Math.min(100,Number(value)||0))}" max="100" aria-label="${escape(label)}"></progress>`;
export const initials=name=>String(name||'').split(' ').slice(0,2).map(s=>s[0]).join('').toUpperCase();
export const aspect={huruf:'Huruf',suku_kata:'Suku kata',kata:'Kata',kalimat:'Kalimat'};
export function listItem(route,label,detail,tile='',badge='',extra='',after='') {return `<a class="list-item" href="#${escape(route)}" ${extra}>${tile?`<span class="tile">${escape(tile)}</span>`:''}<span class="copy"><strong>${escape(label)}</strong><small>${escape(detail)}</small>${after}</span>${badge?`<span class="badge">${escape(badge)}</span>`:''}${arrow}</a>`;}
export const submitButton=form=>Array.from(form.elements).find(control=>control.type==='submit');
export function attachmentError(file,kind){
  if(!file)return 'Pilih berkas terlebih dahulu.';
  if(file.size===0)return 'Berkas kosong. Pilih berkas lain.';
  if(file.size>20*1024*1024)return 'Ukuran berkas maksimal 20 MB.';
  const allowed={image:/\.(jpe?g|png|webp)$/i,audio:/\.(mp3|m4a|wav)$/i,pdf:/\.pdf$/i};
  const mime={image:/^image\/(jpeg|png|webp)$/,audio:/^audio\/(mpeg|mp4|wav|x-wav)$/,pdf:/^application\/pdf$/};
  if(!allowed[kind]?.test(file.name)||file.type&&!mime[kind]?.test(file.type))return 'Jenis berkas tidak sesuai. Pilih format yang didukung.';
  return null;
}
export function bindForm(form,save,{after,buttonText='Simpan data',loadingText='Menyimpan…'}={}) {
  form.addEventListener('submit',async e=>{e.preventDefault();if(form.dataset.busy)return;const out=form.querySelector('.form-error');const blank=Array.from(form.elements).find(control=>control.required&&!control.disabled&&['text','textarea','search'].includes(control.type)&&!control.value.trim());if(blank){out.innerHTML=errorHTML(new Error('Isi kolom wajib sebelum menyimpan.'));blank.focus();return;}form.dataset.busy='1';const b=submitButton(form);b.disabled=true;b.textContent=loadingText;out.innerHTML='';let saved=false;
    try{await save(Object.fromEntries(new FormData(form)),form);saved=true;await after?.();if(document.body.classList.contains('teacher')&&!form.closest('.login'))soundEffects.event('save');}catch(error){if(!saved)soundEffects.event('error');out.innerHTML=saved?errorHTML(new Error('Data tersimpan, tetapi tampilan belum dapat diperbarui. Muat ulang halaman untuk melihatnya.')):errorHTML(error);out.scrollIntoView({block:'nearest'});}finally{delete form.dataset.busy;b.disabled=false;b.textContent=buttonText;}
  });
}
export function formHTML(content,submit='Simpan data'){return `<form>${content}<div class="form-error"></div><button type="submit" class="btn primary wide">${submit}</button></form>`;}
export function fullHeader(back,label,right=''){return `<div class="fullbar"><a class="back" href="#${escape(back)}" aria-label="Kembali"><svg class="arrow" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="m15 6-6 6 6 6"/></svg></a><strong>${label}</strong>${right||'<span></span>'}</div>`;}
