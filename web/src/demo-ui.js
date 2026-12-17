import {errorHTML} from './ui.js';

export function mountDemoLogin(card, role, api, onLogin) {
  const teacher=role==='guru';
  const section=document.createElement('div');
  section.className='demo-login';
  section.innerHTML=`<div class="demo-login-divider"><span>atau</span></div><button type="button" class="btn outline demo-login-button wide" data-demo-role="${role}" disabled>${teacher?'Login dengan akun demo guru':'Login dengan akun demo siswa'}</button><p class="demo-login-description">${teacher?'Jelajahi fitur guru tanpa perlu mendaftar.':'Coba BACATEPAT tanpa perlu mendaftar.'}</p><p class="demo-login-status" role="status" aria-live="polite"></p>`;
  card.append(section);
  const button=section.querySelector('[data-demo-role]');
  const status=section.querySelector('.demo-login-status');
  let available=false;
  let pending=false;
  api.get('auth/demo/availability').then(response=>{
    if(!section.isConnected)return;
    available=response.data?.available===true;
    button.disabled=!available;
    status.textContent=available?'':'Mode demo belum diaktifkan pada server ini.';
  }).catch(()=>{
    if(section.isConnected)status.textContent='Mode demo belum dapat dihubungi. Coba lagi nanti.';
  });
  button.addEventListener('click',async()=>{
    if(!available||pending)return;
    pending=true;
    button.disabled=true;
    button.textContent='Menyiapkan akun demo…';
    section.setAttribute('aria-busy','true');
    status.textContent='Menyiapkan ruang demo…';
    try {
      const response=await api.post('auth/demo/start',{role});
      if(response.data?.user?.role!==role)throw Error('Peran akun demo tidak sesuai. Coba lagi nanti.');
      onLogin(response.data);
    } catch(error) {
      if(section.isConnected)status.innerHTML=errorHTML(error);
    } finally {
      pending=false;
      section.removeAttribute('aria-busy');
      if(section.isConnected){button.disabled=!available;button.textContent=teacher?'Login dengan akun demo guru':'Login dengan akun demo siswa';}
    }
  });
}

export function installDemoIndicator(app,getUser,onOpen) {
  const update=()=>{
    if(!getUser()?.demo?.active)return;
    const header=app.querySelector('.topbar,.fullbar');
    if(!header||header.querySelector('[data-demo-indicator]'))return;
    const button=document.createElement('button');
    button.type='button';
    button.className='demo-indicator';
    button.dataset.demoIndicator='';
    button.textContent='Mode Demo';
    button.title='Anda sedang menggunakan data contoh';
    button.setAttribute('aria-label','Mode Demo, informasi sesi dan keluar');
    (header.querySelector('.audio-topbar-actions')||header).append(button);
  };
  new MutationObserver(update).observe(app,{childList:true,subtree:true});
  app.addEventListener('click',event=>{if(event.target.closest('[data-demo-indicator]'))onOpen();});
}
