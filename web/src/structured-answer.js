import {escape as esc} from './ui.js';

export function structuredAnswer(q) {
 const disabled=q.terkirim?'disabled':'',rules=q.penilaian||{};
 if(['short_answer','essay'].includes(q.tipe))return `<label class="library-block">${q.tipe==='essay'?'Tuliskan jawabanmu':'Jawaban singkat'}<textarea data-written-answer rows="${q.tipe==='essay'?5:2}" maxlength="10000" ${disabled}>${esc(q.jawaban||'')}</textarea></label>${q.tipe==='essay'?'<p>Jawaban ini akan dinilai oleh guru.</p>':''}`;
 if(q.tipe==='word_arrangement')return `<fieldset data-word-order ${disabled}><legend>Susun kata menjadi kalimat</legend><div class="row" data-word-bank>${(rules.kata||[]).map((word,i)=>`<button type="button" class="btn outline" data-word="${i}">${esc(word)}</button>`).join('')}</div><p data-word-result aria-live="polite"></p><button type="button" class="text-btn" data-word-reset>Susun ulang</button></fieldset>`;
 if(q.tipe==='matching')return `<fieldset data-matches ${disabled}><legend>Pasangkan setiap kata</legend>${(rules.kiri||[]).map((left,i)=>`<label class="library-block">${esc(left)}<select data-match="${i}"><option value="">Pilih pasangan</option>${(rules.kanan||[]).map(right=>`<option value="${esc(right)}">${esc(right)}</option>`).join('')}</select></label>`).join('')}</fieldset>`;
 return '';
}

export function bindStructuredAnswer(root,q,onChange,{draft=false}={}) {
 const written=root.querySelector('[data-written-answer]');
 if(written)written.oninput=()=>onChange(written.value.trim());
 const selected=[],words=q.penilaian?.kata||[];
 const redraw=()=>{root.querySelector('[data-word-result]').textContent=selected.map(i=>words[i]).join(' ');onChange(draft||selected.length===words.length?JSON.stringify(selected.map(i=>words[i])):'');};
 root.querySelectorAll('[data-word]').forEach(button=>button.onclick=()=>{selected.push(Number(button.dataset.word));button.disabled=true;redraw();});
 const reset=root.querySelector('[data-word-reset]');if(reset)reset.onclick=()=>{selected.length=0;root.querySelectorAll('[data-word]').forEach(b=>b.disabled=false);redraw();};
 const matches=[...root.querySelectorAll('[data-match]')];
 const change=()=>{const values=matches.map(s=>s.value),complete=values.every(Boolean)&&new Set(values).size===values.length;onChange(draft||complete?JSON.stringify(Object.fromEntries(matches.filter(s=>s.value).map(s=>[q.penilaian.kiri[Number(s.dataset.match)],s.value]))):'');for(const select of matches)for(const option of select.options)option.disabled=!!option.value&&option.value!==select.value&&values.includes(option.value);};
 matches.forEach(select=>select.onchange=change);
 if(q.jawaban){try{const saved=JSON.parse(q.jawaban);if(reset){for(const word of saved){const index=words.findIndex((w,i)=>w===word&&!selected.includes(i));if(index>=0)selected.push(index);}root.querySelector('[data-word-result]').textContent=saved.join(' ');root.querySelectorAll('[data-word]').forEach(b=>b.disabled=q.terkirim||selected.includes(Number(b.dataset.word)));}for(const select of matches)select.value=saved[q.penilaian.kiri[Number(select.dataset.match)]]||'';}catch{/* Older answers may not have a structured response. */}}
}
