import {audioPreferences as preferences,audioSpeeds} from './audio-preferences.js';
const speaker=muted=>`<svg viewBox="0 0 24 24" aria-hidden="true"><path d="M11 4 6 8H3v8h3l5 4z"/>${muted?'<path d="m16 9 5 6m0-6-5 6"/>':'<path d="M15 8a6 6 0 0 1 0 8m3-11a10 10 0 0 1 0 14"/>'}</svg>`;
const labels=['Pelan sekali','Lebih pelan','Biasa','Lebih cepat','Cepat'];
export function audioSettingsButton(){return `<button type="button" class="audio-settings-toggle" data-audio-settings aria-label="Pengaturan suara" aria-haspopup="dialog" aria-expanded="false">${speaker(false)}<span>Audio</span></button>`;}
let panel,trigger,animation;
const reduced=()=>matchMedia('(prefers-reduced-motion: reduce)').matches||document.body.classList.contains('reduced-motion');
export function closeAudioSettings(immediate=false){
  if(!panel?.open)return;
  animation?.cancel();
  const finish=()=>{panel.close();trigger?.setAttribute('aria-expanded','false');if(trigger?.isConnected)trigger.focus({preventScroll:true});};
  if(immediate||reduced()){finish();return;}
  animation=panel.animate([{opacity:1,transform:'translateY(0)'},{opacity:0,transform:'translateY(8px)'}],{duration:110,easing:'ease-in'});
  animation.finished.then(finish).catch(()=>{});
}
export function installAudioSettings(){
  panel=document.createElement('dialog');panel.className='audio-settings-panel';panel.setAttribute('aria-labelledby','audio-settings-title');
  panel.innerHTML=`<div class="audio-settings-grip" aria-hidden="true"></div><header><div><p>SESUAIKAN UNTUKMU</p><h2 id="audio-settings-title">Atur suara</h2></div><button type="button" data-settings-close aria-label="Tutup pengaturan suara">×</button></header><p class="audio-settings-intro">Pilih suara yang nyaman untukmu.</p><section class="audio-volume-section"><div class="audio-settings-label"><h3>Volume</h3><output data-volume-value for="learning-volume">100%</output></div><div class="audio-volume-control"><button type="button" data-audio-mute aria-label="Matikan suara">${speaker(false)}</button><div class="audio-volume-slider"><svg viewBox="0 0 100 8" preserveAspectRatio="none" aria-hidden="true"><rect class="audio-volume-track" width="100" height="8" rx="4"/><rect data-volume-fill width="100" height="8" rx="4"/></svg><input id="learning-volume" type="range" min="0" max="100" step="1" value="100" aria-label="Volume audio"></div>${speaker(false)}</div><p data-mute-status class="audio-settings-hint">Suara aktif</p></section><section class="audio-speed-section"><div class="audio-settings-label"><h3>Kecepatan membaca</h3><span data-speed-label>Biasa</span></div><div class="audio-speed-options" role="group" aria-label="Kecepatan membaca">${audioSpeeds.map((speed,i)=>`<button type="button" data-audio-speed="${speed}" aria-pressed="${speed===1}"><strong>${speed}×</strong><span>${labels[i]}</span><i aria-hidden="true">✓</i></button>`).join('')}</div></section><footer><button type="button" data-audio-reset><span aria-hidden="true">↺</span>Kembalikan ke default</button><p>Rekamanmu tetap memakai suara asli.</p><p class="audio-settings-error" data-settings-error role="status"></p></footer>`;
  document.body.append(panel);
  const autoRead=document.createElement('label');
  autoRead.className='audio-auto-read';
  autoRead.innerHTML='<input type="checkbox" data-audio-auto-read><span>Baca soal otomatis<small>Satu kali saat soal ditampilkan.</small></span>';
  panel.querySelector('footer').before(autoRead);
  const sync=()=>{
    const percent=Math.round(preferences.effectiveVolume*100),muted=percent===0;
    panel.querySelector('[data-volume-value]').textContent=`${percent}%`;
    panel.querySelector('input').value=percent;
    panel.querySelector('input').setAttribute('aria-valuetext',`${percent} persen${muted?', suara dimatikan':''}`);
    panel.querySelector('[data-volume-fill]').setAttribute('width',percent);
    const mute=panel.querySelector('[data-audio-mute]');mute.innerHTML=speaker(muted);mute.setAttribute('aria-label',muted?'Aktifkan suara':'Matikan suara');mute.setAttribute('aria-pressed',String(muted));
    panel.querySelector('[data-mute-status]').textContent=muted?'Suara dimatikan':'Suara aktif';
    panel.querySelector('[data-speed-label]').textContent=labels[audioSpeeds.indexOf(preferences.speed)];
    panel.querySelectorAll('[data-audio-speed]').forEach(b=>b.setAttribute('aria-pressed',String(Number(b.dataset.audioSpeed)===preferences.speed)));
    panel.querySelector('[data-settings-error]').textContent=preferences.error;
    panel.querySelector('[data-audio-auto-read]').checked=preferences.autoReadQuestions;
  };
  preferences.addEventListener('change',sync);sync();
  panel.querySelector('input').addEventListener('input',e=>preferences.apply({volume:Number(e.target.value)/100,muted:false}));
  panel.querySelector('[data-audio-mute]').onclick=()=>preferences.toggleMute();
  panel.querySelector('[data-audio-auto-read]').onchange=e=>preferences.apply({autoReadQuestions:e.target.checked});
  panel.querySelector('[data-audio-reset]').onclick=()=>preferences.reset();
  panel.querySelectorAll('[data-audio-speed]').forEach(b=>b.onclick=()=>preferences.apply({speed:Number(b.dataset.audioSpeed)}));
  panel.querySelector('[data-settings-close]').onclick=()=>closeAudioSettings();
  panel.addEventListener('cancel',e=>{e.preventDefault();closeAudioSettings();});
  panel.addEventListener('click',e=>{const r=panel.getBoundingClientRect();if(e.target===panel&&(e.clientX<r.left||e.clientX>r.right||e.clientY<r.top||e.clientY>r.bottom))closeAudioSettings();});
  const position=()=>{if(!panel.open||!trigger?.isConnected||matchMedia('(max-width: 640px)').matches)return;const r=trigger.getBoundingClientRect(),p=panel.getBoundingClientRect();panel.style.left=`${Math.max(16,Math.min(r.right-p.width,innerWidth-p.width-16))}px`;panel.style.top=`${Math.max(16,Math.min(r.bottom+10,innerHeight-p.height-16))}px`;};
  window.addEventListener('resize',position);
  document.addEventListener('click',e=>{const b=e.target.closest('[data-audio-settings]');if(!b)return;if(panel.open){closeAudioSettings();return;}trigger=b;b.setAttribute('aria-expanded','true');sync();panel.showModal();position();panel.querySelector('[data-settings-close]').focus({preventScroll:true});if(!reduced())animation=panel.animate([{opacity:0,transform:'translateY(8px)'},{opacity:1,transform:'translateY(0)'}],{duration:160,easing:'ease-out'});});
}
