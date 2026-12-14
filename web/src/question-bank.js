import {materialBlocks,hydrateMaterialMedia} from './material-library.js';
import {escape as esc,title,field,textarea,select,link,formHTML,bindForm,aspect,errorHTML,attachmentError} from './ui.js';
import {questionPreviewHTML,bindQuestionPreview} from './question-preview.js';
export const questionTypes={multiple_choice:['pilihan_ganda','Pilihan ganda'],oral_reading:['baca_lisan','Baca lisan'],short_answer:['jawaban_singkat','Jawaban singkat'],essay:['esai','Esai'],audio_comprehension:['pemahaman_audio','Pemahaman audio'],word_arrangement:['susun_kata','Susun kata'],matching:['menjodohkan','Menjodohkan'],true_false:['benar_salah','Benar atau salah']};
export const questionLabel=type=>questionTypes[type]?.[1]||'Jenis belum dikenal';
export function validateQuestionDraft(v,{audioId}={}){
 const text=name=>String(v[name]??'').trim();
 const lines=name=>text(name).split('\n').map(s=>s.trim()).filter(Boolean);
 if(!text('pertanyaan'))return 'Isi pertanyaan sebelum menyimpan.';
 const score=Number(v.skor_maksimal);
 if(!Number.isFinite(score)||score<1||score>1000)return 'Skor maksimal harus antara 1 dan 1000.';
 if(['pilihan_ganda','pemahaman_audio'].includes(v.tipe)){
  const options=lines('opsi');
  if(options.length<2||options.length>10)return 'Isi 2 sampai 10 pilihan jawaban.';
  if(new Set(options.map(s=>s.toLocaleLowerCase('id-ID'))).size!==options.length)return 'Pilihan jawaban tidak boleh sama.';
  if(!options.includes(text('kunci_jawaban')))return 'Pilih kunci yang sama persis dengan salah satu pilihan jawaban.';
 }
 if(v.tipe==='benar_salah'&&!['Benar','Salah'].includes(text('kunci_jawaban')))return 'Pilih kunci Benar atau Salah.';
 if(v.tipe==='baca_lisan'&&!text('teks_target'))return 'Isi target bacaan siswa.';
 if(v.tipe==='esai'&&(!text('contoh_jawaban')||!text('rubrik')))return 'Isi contoh jawaban dan rubrik penilaian esai.';
 if(['jawaban_singkat','susun_kata'].includes(v.tipe)&&!lines('jawaban').length)return 'Isi jawaban yang diterima.';
 if(v.tipe==='susun_kata'&&(lines('jawaban').length!==1||lines('jawaban')[0].split(/\s+/u).length<2))return 'Isi satu susunan kata yang benar, sedikitnya dua kata.';
 if(v.tipe==='menjodohkan'){
  const pairs=lines('pasangan').map(s=>s.split('|').map(x=>x.trim()));
  if(pairs.length<2||pairs.some(p=>p.length!==2||!p[0]||!p[1]))return 'Isi sedikitnya dua pasangan dalam format kiri | kanan.';
 }
 if(v.tipe==='pemahaman_audio'&&!audioId)return 'Unggah audio pertanyaan sebelum menyimpan.';
 return null;
}
export async function questionEditor(ctx,render){
 const id=Number(new URLSearchParams(ctx.route.split('?')[1]).get('id'))||null,epoch=ctx.epoch(),q=id?(await ctx.api.get(`guru/soal/${id}`)).data:{};if(!ctx.isCurrent(epoch))return;
 const rules=typeof q.assessment==='string'?JSON.parse(q.assessment):q.assessment||{};let audioId=rules.audio_id||null,imageId=rules.gambar_id||null;
 render(`<section class="t-page">${link('/guru/soal','← Bank soal','text-btn')}${title('Penyusunan soal',id?'Ubah soal':'Soal baru')}<div class="t-form-card">${formHTML(`<h3>Identitas soal</h3><div class="library-form-grid">${select('tipe','Jenis soal',Object.values(questionTypes),questionTypes[q.question_type]?.[0])}${select('aspek','Aspek',Object.entries(aspect),q.aspect_code)}${select('tingkat_kesulitan','Tingkat',[[1,'1 · Dasar'],[2,'2 · Berkembang'],[3,'3 · Lanjutan']],q.level||1)}</div>${select('materi_id','Materi terkait (opsional)',[['','Tanpa materi'],...ctx.data.materials.map(m=>[m.id,m.title])],q.material_id)}${select('penggunaan','Penggunaan',[['keduanya','Diagnostik dan latihan'],['latihan','Latihan'],['diagnostik','Diagnostik']],{both:'keduanya',practice:'latihan',diagnostic:'diagnostik'}[q.usage_scope])}<h3>Isi soal</h3>${textarea('pertanyaan','Pertanyaan',q.prompt||'','required maxlength="10000"')}${textarea('stimulus','Bacaan pendukung (opsional)',q.stimulus_text||'','maxlength="10000"')}<label>Gambar pendukung<input type="file" data-question-image accept="image/png,image/jpeg,image/webp"></label><p data-image-state>${imageId?'Gambar tersimpan':'Opsional'}</p>${textarea('petunjuk','Petunjuk',q.hint||'','maxlength="4000"')}<section data-types="pilihan_ganda pemahaman_audio">${textarea('opsi','Pilihan jawaban · satu per baris',q.options?.map(o=>o.option_text).join('\n')||'','maxlength="5000"')}</section><section data-types="pilihan_ganda pemahaman_audio benar_salah">${field('kunci_jawaban','Kunci jawaban',q.options?.find(o=>Number(o.is_correct))?.option_text||'','text','maxlength="500"')}<small data-true-hint>Untuk benar/salah, isi kunci “Benar” atau “Salah”.</small></section><section data-types="baca_lisan">${textarea('teks_target','Target bacaan',q.target_text||'','maxlength="500"')}</section><section data-types="jawaban_singkat susun_kata">${textarea('jawaban','Jawaban yang diterima · satu per baris',(rules.jawaban||[]).join('\n'),'maxlength="10000"')}<p>Susun kata: isi satu kalimat lengkap dalam urutan yang benar.</p></section><section data-types="menjodohkan">${textarea('pasangan','Pasangan · satu per baris: kiri | kanan',(rules.pasangan||[]).map(p=>`${p.kiri} | ${p.kanan}`).join('\n'),'maxlength="5000"')}</section><section data-types="esai">${textarea('contoh_jawaban','Contoh jawaban',rules.contoh_jawaban||'','maxlength="10000"')}${textarea('rubrik','Rubrik penilaian',rules.rubrik||'','maxlength="10000"')}<p>Jawaban esai menunggu penilaian guru. Nilai akhir tidak ditampilkan sebelum penilaian selesai.</p></section><section data-types="pemahaman_audio"><label>Audio pertanyaan<input type="file" data-question-audio accept="audio/mpeg,audio/mp4,audio/wav"></label><p data-audio-state>${audioId?'Audio tersimpan':'Audio wajib diunggah'}</p></section>${field('skor_maksimal','Skor maksimal',rules.skor_maksimal||100,'number','required min="1" max="1000" step="0.01"')}${textarea('umpan_balik','Penjelasan setelah penilaian',q.explanation||'','maxlength="4000"')}<p>Soal tersimpan sebagai draf. Periksa kembali sebelum menyetujuinya.</p>`,'Simpan soal')}</div></section>`);
 const card=document.querySelector('.t-form-card');
 const layout=document.createElement('div');layout.className='question-editor-layout';card.before(layout);layout.append(card);
 const host=document.createElement('aside');host.className='question-preview-desktop';host.dataset.previewHost='';layout.append(host);
 const mobileButton=document.createElement('button');mobileButton.type='button';mobileButton.className='btn outline question-preview-mobile';mobileButton.textContent='Pratinjau Soal';layout.before(mobileButton);
 const form=card.querySelector('form');
 let dirty=false;
 form.addEventListener('input',()=>{dirty=true;});
 form.addEventListener('change',()=>{dirty=true;});
 const beforeUnload=event=>{if(dirty){event.preventDefault();event.returnValue='';}};
 const routeGuard=event=>{const anchor=event.target.closest('a[href^="#/"]');if(!anchor||!form.isConnected||!dirty)return;if(!window.confirm('Perubahan soal belum disimpan. Tinggalkan halaman?'))event.preventDefault();else dirty=false;};
 window.addEventListener('beforeunload',beforeUnload);
 document.addEventListener('click',routeGuard,true);
 const removeGuards=()=>{window.removeEventListener('beforeunload',beforeUnload);document.removeEventListener('click',routeGuard,true);};
 function update(){for(const box of form.querySelectorAll('[data-types]')){const visible=box.dataset.types.split(' ').includes(form.elements.tipe.value);box.hidden=!visible;box.querySelectorAll('input,textarea').forEach(e=>e.disabled=!visible);}form.querySelector('[data-true-hint]').hidden=form.elements.tipe.value!=='benar_salah';}
 const line=name=>form.elements[name]?.value?.trim()||'';
 const list=name=>line(name).split('\n').map(x=>x.trim()).filter(Boolean);
 let previewImage=null,previewAudio=null,lastImageFile=null,lastAudioFile=null,previewCleanup=()=>{};
 const currentQuestion=()=>{
   const imageFile=form.querySelector('[data-question-image]').files[0],audioFile=form.querySelector('[data-question-audio]').files[0];
   if(imageFile!==lastImageFile){if(previewImage)URL.revokeObjectURL(previewImage);lastImageFile=imageFile;previewImage=imageFile?URL.createObjectURL(imageFile):null;}
   if(audioFile!==lastAudioFile){if(previewAudio)URL.revokeObjectURL(previewAudio);lastAudioFile=audioFile;previewAudio=audioFile?URL.createObjectURL(audioFile):null;}
   const type=Object.entries(questionTypes).find(([,v])=>v[0]===line('tipe'))?.[0]||'multiple_choice';
   const assessment={...rules,jawaban:list('jawaban'),pasangan:list('pasangan').map(value=>{const [kiri,kanan]=value.split('|').map(x=>x.trim());return{kiri,kanan};}),rubrik:line('rubrik'),contoh_jawaban:line('contoh_jawaban'),skor_maksimal:Number(line('skor_maksimal'))||100};
   if(previewImage)delete assessment.gambar_id;else if(imageId)assessment.gambar_id=imageId;
   if(previewAudio)delete assessment.audio_id;else if(audioId)assessment.audio_id=audioId;
   return {question_type:type,prompt:line('pertanyaan'),stimulus_text:line('stimulus'),hint:line('petunjuk'),target_text:line('teks_target'),options:list('opsi').map(option_text=>({option_text})),previewImage,previewAudio,assessment};
 };
 const renderPreview=target=>{previewCleanup();const question=currentQuestion();target.innerHTML=questionPreviewHTML(question);previewCleanup=bindQuestionPreview(target,question,ctx);};
 const previewUpdate=()=>{if(host.isConnected)renderPreview(host);};
 form.elements.tipe.onchange=()=>{update();previewUpdate();};update();previewUpdate();
 form.addEventListener('input',previewUpdate);form.addEventListener('change',previewUpdate);
 mobileButton.onclick=()=>{ctx.modal('Pratinjau Soal',`<div data-mobile-question-preview>${questionPreviewHTML(currentQuestion())}</div>`);const dialog=document.querySelector('#dialog');dialog.classList.add('question-preview-dialog');const cleanup=bindQuestionPreview(dialog,currentQuestion(),ctx);dialog.addEventListener('close',()=>{cleanup();dialog.classList.remove('question-preview-dialog');},{once:true});};
 window.addEventListener('hashchange',()=>{removeGuards();previewCleanup();if(previewImage)URL.revokeObjectURL(previewImage);if(previewAudio)URL.revokeObjectURL(previewAudio);},{once:true});
 let uploads=0;const failedUploads=new Set();
 for(const kind of ['audio','image'])form.querySelector(`[data-question-${kind}]`).onchange=async e=>{const file=e.target.files[0];if(!file)return;const state=form.querySelector(`[data-${kind}-state]`),issue=attachmentError(file,kind);if(issue){failedUploads.add(kind);state.textContent=issue;return;}const data=new FormData();data.append('file',file);uploads++;form.querySelector('[type=submit]').disabled=true;state.textContent='Mengunggah…';try{const asset=(await ctx.api.post('guru/lampiran',data)).data.id;if(kind==='audio')audioId=asset;else imageId=asset;failedUploads.delete(kind);state.textContent='Lampiran tersimpan';}catch(err){failedUploads.add(kind);state.textContent=`${err.message} Pilih kembali berkas untuk mencoba lagi.`;}finally{uploads--;form.querySelector('[type=submit]').disabled=uploads>0;}};
 bindForm(form,async v=>{if(uploads)throw Error('Tunggu hingga lampiran selesai diunggah.');if(failedUploads.size)throw Error('Lampiran belum tersimpan. Pilih kembali berkas yang gagal diunggah.');const validation=validateQuestionDraft(v,{audioId});if(validation)throw Error(validation);const assessment={skor_maksimal:Number(v.skor_maksimal),...(imageId?{gambar_id:imageId}:{})};if(v.tipe==='esai')Object.assign(assessment,{contoh_jawaban:v.contoh_jawaban,rubrik:v.rubrik});if(['jawaban_singkat','susun_kata'].includes(v.tipe))assessment.jawaban=v.jawaban.split('\n').map(x=>x.trim()).filter(Boolean);if(v.tipe==='menjodohkan')assessment.pasangan=v.pasangan.split('\n').filter(x=>x.trim()).map(line=>{const [kiri,kanan]=line.split('|').map(x=>x.trim());return{kiri,kanan};});if(v.tipe==='pemahaman_audio')assessment.audio_id=audioId;
 const data={pertanyaan:v.pertanyaan.trim(),stimulus:v.stimulus.trim(),petunjuk:v.petunjuk.trim(),umpan_balik:v.umpan_balik.trim(),aspek:v.aspek,tipe:v.tipe,penggunaan:v.penggunaan,tingkat_kesulitan:Number(v.tingkat_kesulitan),materi_id:v.materi_id?Number(v.materi_id):null,penilaian:assessment,...(v.kunci_jawaban?{kunci_jawaban:v.kunci_jawaban.trim()}:{}),...(v.teks_target?{teks_target:v.teks_target.trim()}:{})};if(v.opsi)data.opsi_jawaban=v.opsi.split('\n').map(x=>x.trim()).filter(Boolean);
 const result=await ctx.api.request(`guru/soal${id?`/${id}`:''}`,{method:id?'PUT':'POST',data});dirty=false;removeGuards();ctx.navigate(`/guru/soal/${result.data.id}`);},{buttonText:'Simpan soal'});
}

export async function questionDetail(ctx,render){
 const id=Number(ctx.route.split('?')[0].split('/')[3]),epoch=ctx.epoch(),q=(await ctx.api.get(`guru/soal/${id}`)).data;if(!ctx.isCurrent(epoch))return;const a=typeof q.assessment==='string'?JSON.parse(q.assessment):q.assessment||{};
 if(new URLSearchParams(ctx.route.split('?')[1]).has('preview')){
   render(`<article class="t-page">${link('/guru/soal','← Bank soal','text-btn')}<h1>Pratinjau Soal</h1><p>Interaksi ini tidak membuat jawaban atau nilai siswa.</p>${questionPreviewHTML({...q,assessment:a})}<div class="row actions">${link(`/guru/soal/${id}`,'Detail soal','btn outline')}${link(`/guru/formulir/soal?id=${id}`,'Ubah soal','btn primary')}</div></article>`);
   const cleanup=bindQuestionPreview(document.querySelector('.t-page'),{...q,assessment:a},ctx);
   window.addEventListener('hashchange',cleanup,{once:true});
   return;
 }
 render(`<article class="t-page library-reader">${link('/guru/soal','← Bank soal','text-btn')}${title(questionLabel(q.question_type),q.prompt)}<p>${esc(aspect[q.aspect_code])} · Tingkat ${q.level} · ${esc(({draft:'Draf',approved:'Disetujui',rejected:'Ditolak',inactive:'Nonaktif'})[q.review_status])}</p>${q.stimulus_text?`<section class="library-objectives">${esc(q.stimulus_text)}</section>`:''}${materialBlocks([...(a.gambar_id?[{jenis:'image',lampiran_id:a.gambar_id}]:[]),...(a.audio_id?[{jenis:'audio',lampiran_id:a.audio_id}]:[])])}${q.hint?`<p>Petunjuk: ${esc(q.hint)}</p>`:''}<ol>${q.options.map(o=>`<li>${esc(o.option_text)} ${Number(o.is_correct)?'✓ Kunci jawaban':''}</li>`).join('')}</ol>${q.target_text?`<p>Target bacaan: ${esc(q.target_text)}</p>`:''}${a.jawaban?`<p>Jawaban: ${esc(a.jawaban.join(' / '))}</p>`:''}${a.pasangan?`<dl>${a.pasangan.map(p=>`<dt>${esc(p.kiri)}</dt><dd>${esc(p.kanan)}</dd>`).join('')}</dl>`:''}${a.rubrik?`<h3>Rubrik</h3><p class="material-content">${esc(a.rubrik)}</p><h3>Contoh jawaban</h3><p>${esc(a.contoh_jawaban)}</p>`:''}<p>Skor maksimal: ${a.skor_maksimal||100}</p><div class="row actions">${link(`/guru/formulir/soal?id=${id}`,'Ubah soal','btn outline')}<button class="btn primary" data-approve>${q.review_status==='approved'?'Nonaktifkan':'Setujui soal'}</button><button class="text-btn danger" data-delete>Hapus soal</button></div><div role="status" data-error></div></article>`);
 document.querySelector('[data-approve]').onclick=async e=>{e.target.disabled=true;try{const r=await ctx.api.patch(`guru/soal/${id}/review`,{status_review:q.review_status==='approved'?'nonaktif':'disetujui'});ctx.navigate(`/guru/soal/${r.data.id}`);}catch(err){document.querySelector('[data-error]').innerHTML=errorHTML(err);e.target.disabled=false;}};
 document.querySelector('[data-delete]').onclick=()=>{
  ctx.modal('Hapus soal?', '<p>Soal yang sudah digunakan tetap dilindungi. Tindakan ini tidak dapat dibatalkan.</p><button class="btn danger" data-confirm-delete>Hapus soal</button><p role="status" data-delete-error></p>');
  const dialog=document.querySelector('#dialog'),button=dialog.querySelector('[data-confirm-delete]');
  button.onclick=async()=>{button.disabled=true;try{await ctx.api.request(`guru/soal/${id}`,{method:'DELETE'});dialog.close();ctx.navigate('/guru/soal');}catch(err){dialog.querySelector('[data-delete-error]').textContent=err.message;button.disabled=false;}};
 };
 await hydrateMaterialMedia(document.querySelector('.library-reader'),ctx);

}
