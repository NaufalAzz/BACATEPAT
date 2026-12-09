const sun='<svg viewBox="0 0 24 24" aria-hidden="true"><circle cx="12" cy="12" r="4"/><path d="M12 2v2m0 16v2M2 12h2m16 0h2M5 5l1.5 1.5m11 11L19 19M5 19l1.5-1.5m11-11L19 5"/></svg>';
const moon='<svg viewBox="0 0 24 24" aria-hidden="true"><path d="M20 14.5A8.5 8.5 0 0 1 9.5 4 8.5 8.5 0 1 0 20 14.5Z"/></svg>';
export function installThemeControl(app){
 const root=document.documentElement,button=document.createElement('button');button.type='button';button.className='theme-toggle';button.dataset.themeToggle='';
 const tintBrowser=()=>{const bodyColor=getComputedStyle(document.body).backgroundColor;document.querySelector('meta[name=theme-color]')?.setAttribute('content',bodyColor==='rgba(0, 0, 0, 0)'?getComputedStyle(root).backgroundColor:bodyColor);};
 const sync=()=>{tintBrowser();const dark=root.dataset.theme==='dark';button.innerHTML=dark?sun:moon;button.setAttribute('aria-label',dark?'Gunakan mode terang':'Gunakan mode gelap');button.title=button.getAttribute('aria-label');button.setAttribute('aria-pressed',String(dark));};sync();
 button.onclick=()=>{root.dataset.theme=root.dataset.theme==='dark'?'light':'dark';try{localStorage.setItem('bacatepat.theme',root.dataset.theme);}catch{document.querySelector('#notice').textContent='Tema berlaku sementara. Penyimpanan perangkat tidak tersedia.';}sync();};
 window.addEventListener('storage',event=>{if(event.key==='bacatepat.theme'){root.dataset.theme=event.newValue==='dark'?'dark':'light';sync();}});
 const place=()=>{
  root.dataset.role=location.hash.includes('/guru')?'teacher':'student';tintBrowser();
  let host=app.querySelector('.topbar .audio-topbar-actions,.exercise-header .audio-topbar-actions,.fullbar .audio-topbar-actions');
  if(!host){const bar=app.querySelector('.topbar,.fullbar,.t-title-row');if(bar){host=bar.querySelector(':scope>.theme-header-actions');if(!host){host=document.createElement('div');host.className='theme-header-actions';const last=bar.lastElementChild;if(!bar.matches('.t-title-row')&&last&&last.tagName!=='STRONG'&&!last.classList.contains('back'))host.append(last);bar.append(host);}}}
  if(!host){host=app.querySelector('.theme-welcome-control');if(!host){host=document.createElement('div');host.className='theme-welcome-control';app.append(host);}}
  if(button.parentNode!==host)host.insertBefore(button,host.querySelector('.avatar,.text-btn'));
 };
 new MutationObserver(place).observe(app,{childList:true,subtree:true});place();requestAnimationFrame(()=>root.classList.add('theme-ready'));
}
