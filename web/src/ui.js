import {soundEffects} from './sound-runtime.js';
export const escape = v => String(v??'').replace(/[&<>"']/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c]));
export const img=(name,cls='icon',alt='')=>name==='brand-student'||name==='brand-teacher'?`<span class="brand-picture ${cls}"><img class="brand-light" src="/assets/images/reference/${name}.png" alt="${escape(alt)}"><img class="brand-dark" src="/assets/images/reference/${name}-dark.png" alt="${escape(alt)}"></span>`:`<img class="${cls}" src="/assets/images/reference/${name}.png" alt="${escape(alt)}">`;
export const arrow='<svg class="arrow" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M4 12h16m-6-6 6 6-6 6"/></svg>';
export const speaker='<svg class="speaker" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M11 5 6 9H2v6h4l5 4Z"/><path d="M15 8a6 6 0 0 1 0 8M18 4a11 11 0 0 1 0 16"/></svg>';
export const link=(route,label,cls='btn')=>`<a class="${cls}" href="#${escape(route)}">${label}</a>`;
export const title=(small,big)=>`<header class="page-title"><p class="eyebrow">${escape(small)}</p><h2>${escape(big)}</h2></header>`;
export const empty=(message='Belum ada data untuk ditampilkan.')=>`<div class="empty">${escape(message)}</div>`;
export const errorHTML=e=>`<div class="error" role="alert">${escape(e.message||e)}${e.errors?Object.entries(e.errors).map(([k,v])=>`<p>${escape(k)}: ${escape(v.join(' '))}</p>`).join(''):''}</div>`;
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
export function bindForm(form,save,{after,buttonText='Simpan data'}={}) {
  form.addEventListener('submit',async e=>{e.preventDefault();if(form.dataset.busy)return;form.dataset.busy='1';const b=submitButton(form),out=form.querySelector('.form-error');b.disabled=true;b.textContent='Menyimpan…';out.innerHTML='';
    try{await save(Object.fromEntries(new FormData(form)),form);await after?.();if(document.body.classList.contains('teacher')&&!form.closest('.login'))soundEffects.event('save');}catch(error){soundEffects.event('error');out.innerHTML=errorHTML(error);out.scrollIntoView({block:'nearest'});}finally{delete form.dataset.busy;b.disabled=false;b.textContent=buttonText;}
  });
}
export function formHTML(content,submit='Simpan data'){return `<form>${content}<div class="form-error"></div><button type="submit" class="btn primary wide">${submit}</button></form>`;}
export function fullHeader(back,label,right=''){return `<div class="fullbar"><a class="back" href="#${escape(back)}" aria-label="Kembali"><svg class="arrow" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="m9 6 6 6-6 6"/></svg></a><strong>${label}</strong>${right||'<span></span>'}</div>`;}
