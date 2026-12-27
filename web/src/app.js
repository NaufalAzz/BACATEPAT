import {assignmentPage,assignmentRunner} from './assignments.js';
import {questionEditor,questionDetail} from './question-bank.js';
import {materialLibrary,closeMaterialMedia} from './material-library.js';
import {installThemeControl} from './theme.js';
import {installAudioSettings,closeAudioSettings,audioSettingsButton} from './audio-settings.js';
import {Api} from './api.js';
import {LocalAudio,Microphone} from './audio.js';
import {escape as esc,img,arrow,link,title,errorHTML,field,button,bindForm,formHTML} from './ui.js';
import {studentPage,alphabetPage,exercisePage} from './student.js';
import {teacherPage,teacherForm,reviewPage} from './teacher.js';
import {teacherSections,teacherNavKey} from './teacher-navigation.js';
import {studioPage} from './studio.js';
import {mountDemoLogin,installDemoIndicator} from './demo-ui.js';
import {androidDownloadPage} from './android-download.js';
import {teacherIcon} from './teacher-icons.js';
import {showSignature} from './welcome-motion.js';
import {installStickyHeader} from './sticky-header.js';
import './living-world.js';
import {soundEffects} from './sound-runtime.js';
import {loadingContent} from './loading-view.js';
const app=document.querySelector('#app'),dialog=document.querySelector('#dialog');
const cfg=await fetch('/config.json').then(r=>{if(!r.ok)throw Error();return r.json();}).then(c=>{if(typeof c.apiBase!=='string'||!c.apiBase)throw Error();return c;}).catch(()=>null);
export const api=new Api(cfg?.apiBase);
const audio=new LocalAudio(),mic=new Microphone(audio);
soundEffects.mediaActive=()=>['loading','playing','paused'].includes(audio.state)||['loading','recording'].includes(mic.state)||[...document.querySelectorAll('video,audio')].some(el=>!el.paused&&!el.ended);
mic.beforeCapture=()=>soundEffects.play('recordStart',{awaitEnd:true});
let previousMicState=mic.state;
mic.addEventListener('change',()=>{if(mic.state==='ready'&&previousMicState==='recording')soundEffects.event('recordStop');if(mic.state==='recording'||mic.state==='loading')soundEffects.stop();previousMicState=mic.state;});
audio.addEventListener('change',()=>{if(audio.state==='playing'||audio.state==='loading')soundEffects.stop();});
const state={user:null,data:null,route:'/',audio,mic,api,epoch:0};
for(const pref of ['large-text','reduced-motion'])if(sessionStorage.getItem(`bacatepat.${pref}`)==='true')document.body.classList.add(pref);
installAudioSettings();
installThemeControl(app);
installStickyHeader();
let activeRequest;
export const routes=['/','/unduh/android','/login/siswa','/login/guru','/siswa/beranda','/siswa/latihan','/siswa/baca-suara','/siswa/huruf','/siswa/materi','/siswa/materi/:id','/siswa/kerjakan','/siswa/diagnostik','/siswa/kemajuan','/siswa/riwayat','/siswa/evaluasi','/siswa/profil','/guru/ringkasan','/guru/siswa','/guru/siswa/:id','/guru/kelas','/guru/kelas/:id','/guru/materi','/guru/materi/:id','/guru/studio','/guru/soal','/guru/soal/:id','/guru/diagnostik','/guru/diagnostik/:id','/guru/rekaman','/guru/perkembangan','/guru/laporan','/guru/pendampingan','/guru/lainnya','/guru/profil','/guru/formulir/:jenis'];
function notice(message){
  const n=document.querySelector('#notice');
  clearTimeout(notice.timer);
  clearTimeout(notice.clearTimer);
  n.classList.remove('is-dismissing');
  n.textContent=message;
  notice.timer=setTimeout(()=>{
    n.classList.add('is-dismissing');
    notice.clearTimer=setTimeout(()=>{n.textContent='';n.classList.remove('is-dismissing');},300);
  },4700);
  if(state.user?.role==='guru'&&!document.querySelector('form[data-busy]')&&/tersimpan|diperbarui|disetujui|berhasil/i.test(message))soundEffects.event('save');
  else if(/gagal|tidak dapat|kesalahan/i.test(message))soundEffects.event('error');
}
function navigate(path){if(location.hash.slice(1)===path)render();else location.hash=path;}
async function refresh(){const token=api.token,signal=activeRequest?.signal;const r=await api.get('auth/learning-data',{signal});if(token===api.token&&!signal?.aborted)state.data=r.data;}
function modal(heading,html){dialog.innerHTML=`<h2 id="dialog-title">${esc(heading)}</h2>${html}<button class="btn wide" data-close>Tutup</button>`;dialog.querySelector('[data-close]').onclick=()=>dialog.close();dialog.setAttribute('aria-labelledby','dialog-title');dialog.showModal();}
installDemoIndicator(app,()=>state.user,()=>{
  const expires=state.user?.demo?.expires_at;
  const expiration=expires?new Date(expires.replace(' ','T')).toLocaleString('id-ID',{dateStyle:'medium',timeStyle:'short'}):'dalam waktu terbatas';
  modal('Mode Demo',`<p>Anda sedang menggunakan data contoh sebagai ${state.user?.role==='guru'?'Guru':'Siswa'}. Sesi berakhir ${esc(expiration)}.</p><div class="row demo-modal-actions">${button('demo-reset','Atur ulang ruang demo','btn outline')}${button('demo-exit','Keluar dari demo','btn primary')}</div><p data-demo-status role="status"></p>`);
  dialog.querySelector('[data-action=demo-reset]').onclick=async event=>{
    if(!confirm('Semua perubahan di ruang demo ini akan hilang. Atur ulang?'))return;
    event.target.disabled=true;
    try{const result=await api.post('auth/demo/reset');api.setToken(result.data.token);state.user=result.data.user;state.data=null;dialog.close();render();}
    catch(error){dialog.querySelector('[data-demo-status]').innerHTML=errorHTML(error);event.target.disabled=false;}
  };
  dialog.querySelector('[data-action=demo-exit]').onclick=async event=>{
    event.target.disabled=true;
    try{await api.post('auth/logout');api.setToken('');state.user=null;state.data=null;dialog.close();navigate('/');}
    catch(error){dialog.querySelector('[data-demo-status]').innerHTML=errorHTML(error);event.target.disabled=false;}
  };
});
const ctx={...state,notice,navigate,refresh,modal,mount:mountPage,teacherLayout:html=>layout(html,true),get user(){return state.user;},get data(){return state.data;},get route(){return state.route;},isCurrent:epoch=>epoch===state.epoch,epoch:()=>state.epoch};
let teacherCollapsed=localStorage.getItem('bacatepat.teacher.sidebar.collapsed')==='true';
let teacherDrawerOpen=false;
function teacherSidebar(){
  const active=teacherNavKey(state.route);
  requestAnimationFrame(()=>{const nav=document.querySelector('.teacher-nav'),item=nav?.querySelector('a.active');if(nav&&item){const top=item.offsetTop-nav.offsetTop; if(top<nav.scrollTop)nav.scrollTop=top-8;else if(top+item.offsetHeight>nav.scrollTop+nav.clientHeight)nav.scrollTop=top+item.offsetHeight-nav.clientHeight+8;}});
  const groups=teacherSections.map(section=>`<div class="teacher-nav-section"><p class="teacher-nav-heading">${section.title}</p>${section.items.map(([path,label,icon])=>`<a href="#/guru/${path}" title="${label}" aria-label="${label}" class="${active===path?'active':''}" ${active===path?'aria-current="page"':''}>${teacherIcon(icon)}<span class="teacher-nav-label">${label}</span></a>`).join('')}</div>`).join('');
  return `<aside class="sidebar teacher-sidebar" id="teacher-sidebar" aria-label="Navigasi guru">${img('brand-teacher','brand','BACATEPAT')}<p class="caption">Ruang guru</p><button class="teacher-sidebar-collapse" type="button" data-teacher-nav="collapse" aria-label="${teacherCollapsed?'Perluas':'Ringkas'} sidebar" title="${teacherCollapsed?'Perluas':'Ringkas'} sidebar" aria-expanded="${!teacherCollapsed}">${teacherCollapsed?'›':'‹'}</button><nav class="nav teacher-nav" aria-label="Menu guru">${groups}</nav><div class="sidebar-footer teacher-sidebar-account"><span class="avatar">${esc(state.user.nama[0])}</span><span><strong>${esc(state.user.nama)}</strong><small>Guru</small></span></div></aside>`;
}
function layout(content,teacher=false){
  const role=teacher?'guru':'siswa',nav=teacher?[['ringkasan','Ringkasan','home'],['siswa','Siswa','students'],['kelas','Kelas','classes'],['materi','Materi','book'],['lainnya','Lainnya','more']]:[['beranda','Beranda','home'],['materi','Materi Belajar','book'],['latihan','Latihan & Tugas','book'],['kemajuan','Kemajuan','progress'],['profil','Profil','profile']];
  const active=state.route.split('?')[0].split('/')[2],current=['ringkasan','beranda'].includes(active)?'':teacher?teacherSections.flatMap(section=>section.items).find(([path])=>path===teacherNavKey(state.route))?.[1]||'':!teacher&&['latihan','baca-suara'].includes(active)?'Latihanku':!teacher&&active==='kemajuan'?'Kemajuanku':nav.find(([p])=>p===active)?.[1]||({evaluasi:'Evaluasi',riwayat:'Riwayat'}[active]||'');
  const navActive=({tugas:'latihan','baca-suara':'latihan',diagnostik:'latihan',riwayat:'kemajuan',evaluasi:'kemajuan'})[active]||active;
  const journalPage=!teacher&&['riwayat','evaluasi'].includes(active);
  if(teacher)return `<div class="shell teacher-shell ${teacherCollapsed?'teacher-sidebar-collapsed':''} ${teacherDrawerOpen?'teacher-drawer-open':''}">${teacherSidebar()}<button class="teacher-drawer-backdrop" type="button" data-teacher-nav="close" aria-label="Tutup menu"></button><header class="topbar"><button class="teacher-drawer-toggle" type="button" data-teacher-nav="drawer" aria-controls="teacher-sidebar" aria-expanded="${teacherDrawerOpen}" aria-label="${teacherDrawerOpen?'Tutup':'Buka'} menu guru">☰</button><span>${esc(current)}</span><div class="audio-topbar-actions"><a class="avatar" href="#/guru/profil" aria-label="Buka profil">${esc(state.user.nama[0])}</a></div></header><main id="main" class="content" tabindex="-1">${content}</main></div>`;
  return `<div class="shell"><aside class="sidebar">${img('brand-student','brand','BACATEPAT')}<p class="caption">Ruang belajar</p><p class="eyebrow">Menu utama</p><nav class="nav" aria-label="Menu utama">${nav.map(([p,label,icon])=>`<a href="#/${role}/${p}" class="${navActive===p?'active':''}" aria-label="${esc(label)}" ${navActive===p?`aria-current="${active===p?'page':'location'}"`:''}>${img(`siswa-nav-${icon}`)}<span class="nav-label-full" aria-hidden="true">${esc(label)}</span><span class="nav-label-mobile" aria-hidden="true">${esc(({materi:'Materi',latihan:'Latihan'})[p]||label)}</span></a>`).join('')}</nav><a class="sidebar-footer" href="#/${role}/profil"><span class="avatar">${esc(state.user.nama[0])}</span><span><strong>${esc(state.user.nama)}</strong><small>Siswa · Kelas ${esc(state.user.kelas)}</small></span>${arrow}</a></aside><header class="topbar ${journalPage?'journal-topbar':''}">${journalPage?img('brand-student','journal-topbar-brand','BACATEPAT'):''}<span class="${journalPage?'journal-topbar-section':''}">${esc(current)}${active==='beranda'?'<span class="student-mobile-title">Beranda</span>':''}</span><div class="audio-topbar-actions">${['materi','latihan','baca-suara','diagnostik'].includes(active)?audioSettingsButton():''}<a class="avatar" href="#/${role}/profil" aria-label="Buka profil">${esc(state.user.nama[0])}</a></div></header><main id="main" class="content" tabindex="-1">${content}</main></div>`;
}
function mountPage(content,teacher=false){
  const shell=app.querySelector('.shell');
  if(!shell||shell.classList.contains('teacher-shell')!==teacher){app.innerHTML=layout(content,teacher);return;}
  const template=document.createElement('div');template.innerHTML=layout('',teacher);
  const nextHeader=template.querySelector('.topbar'),header=shell.querySelector('.topbar');
  if(nextHeader&&header)header.replaceChildren(...nextHeader.childNodes);
  shell.querySelector('#main').innerHTML=content;
  if(teacher){
    shell.classList.toggle('teacher-sidebar-collapsed',teacherCollapsed);
    shell.classList.remove('teacher-drawer-open');
    const active=teacherNavKey(state.route);
    shell.querySelectorAll('.teacher-nav a').forEach(item=>{
      const selected=item.getAttribute('href')===`#/guru/${active}`;
      item.classList.toggle('active',selected);
      if(selected)item.setAttribute('aria-current','page');else item.removeAttribute('aria-current');
    });
  }else{
    const active=state.route.split('?')[0].split('/')[2];
    const navActive=({tugas:'latihan','baca-suara':'latihan',diagnostik:'latihan',riwayat:'kemajuan',evaluasi:'kemajuan'})[active]||active;
    shell.querySelectorAll('.nav a').forEach(item=>{
      const selected=item.getAttribute('href')===`#/${state.user.role}/${navActive}`;
      item.classList.toggle('active',selected);
      if(selected)item.setAttribute('aria-current',active===navActive?'page':'location');else item.removeAttribute('aria-current');
    });
  }
  window.scrollTo?.(0,0);
}
function welcome(){return `<main id="main" class="welcome">${img('brand-student','brand','BACATEPAT')}<div class="welcome-art" aria-hidden="true"><div class="letter-block">ba</div><div class="letter-block">ca</div><span class="orbit-dot first"></span><span class="orbit-dot second"></span></div><section class="welcome-copy"><p class="eyebrow">Belajar membaca, setahap demi setahap</p><h1>Bunyi menjadi kata.<br>Kata menjadi cerita.</h1><p>BACATEPAT menemani setiap kemajuan membaca dengan cara yang hangat dan terarah.</p><div class="welcome-actions">${link('/login/siswa',`Saya Siswa ${arrow}`,'btn primary')}${link('/login/guru',`Saya Guru ${arrow}`,'btn outline')}</div><small>Masuk dengan akun yang diberikan oleh sekolah.</small></section></main>`;}
function login(role){const teacher=role==='guru';app.innerHTML=`<main id="main" class="login"><section class="login-intro">${link('/','‹ &nbsp; Pilih peran lain','login-back')}<div class="row between">${img(`brand-${teacher?'teacher':'student'}`,'brand','BACATEPAT')}<span class="badge eyebrow">Ruang ${role}</span></div><p class="eyebrow">Selamat datang kembali</p><h1>${teacher?'Mari dampingi<br>langkah mereka.':'Siap membaca hari<br>ini?'}</h1><p>${teacher?'Masuk untuk melihat perkembangan kelas.':'Masukkan nama pengguna dari Gurumu.'}</p></section><section class="login-zone"><div class="login-card"><h2 class="login-card-title">${teacher?'Login Guru':'Login Siswa'}</h2>${formHTML(`${field('username','Nama pengguna','','text',`required autocomplete="username" maxlength="50" placeholder="Contoh: ${teacher?'rina.guru':'andi.1a'}"`)}<div class="field password-field"><label>Kata sandi<input name="password" type="password" required minlength="8" maxlength="72" autocomplete="current-password" placeholder="Masukkan kata sandi"></label><button type="button" data-password>Lihat</button></div>`,teacher?'Masuk ke ruang guru':'Masuk sebagai siswa')}</div><button class="text-btn demo-link" data-account>Bantuan akun</button></section></main>`;
  mountDemoLogin(app.querySelector('.login-card'),role,api,({token,user})=>{api.setToken(token);state.user=user;state.data=null;navigate(`/${user.role}/${user.role==='guru'?'ringkasan':'beranda'}`);});
  app.querySelector('.login-card').insertAdjacentHTML('beforeend','<a class="android-login-link" href="#/unduh/android">Unduh aplikasi Android <span aria-hidden="true">→</span></a>');
  app.querySelector('.login-card').append(app.querySelector('[data-account]'));
  const f=app.querySelector('form');app.querySelector('[data-password]').onclick=e=>{const p=f.elements.password;p.type=p.type==='password'?'text':'password';e.target.textContent=p.type==='password'?'Lihat':'Sembunyikan';};
  app.querySelector('[data-account]').onclick=()=>modal('Akses akun','<p>Gunakan akun yang diberikan sekolah. Siswa dapat meminta guru mengatur ulang kata sandi. Hubungi pengelola untuk akun guru.</p>');
  bindForm(f,async d=>{const r=await api.post('auth/login',{...d,role,device_name:'BACATEPAT Website'});api.setToken(r.data.token);state.user=r.data.user;state.data=null;navigate(`/${role}/${teacher?'ringkasan':'beranda'}`);},{buttonText:teacher?'Masuk ke ruang guru':'Masuk sebagai siswa',loadingText:'Sedang masuk…'});
}
async function render(){teacherDrawerOpen=false;closeMaterialMedia();closeAudioSettings(true);soundEffects.stop();const epoch=++state.epoch;activeRequest?.abort();activeRequest=new AbortController();api.setNavigationSignal(activeRequest.signal);audio.stop();mic.cancel();if(dialog.open)dialog.close();state.route=location.hash.slice(1)||'/';const teacher=state.route.startsWith('/guru')||state.route==='/login/guru';document.body.classList.toggle('teacher',teacher);document.title='BACATEPAT';
  if(!cfg){app.innerHTML='<main id="main" class="fullpage"><h1>Konfigurasi website belum tersedia.</h1><p>Periksa config.json dan konfigurasi API pada deployment.</p><a class="btn" href="/">Muat ulang</a></main>';return;}
  if(state.route==='/'){app.innerHTML=welcome();return;}
  if(state.route==='/unduh/android'){document.title='Unduh BACATEPAT untuk Android';app.innerHTML=androidDownloadPage(cfg.androidRelease,cfg.siteUrl);return;}
  if(state.route.startsWith('/login/')){login(teacher?'guru':'siswa');return;}
  if(state.user){if(!app.querySelector('.shell'))mountPage(loadingContent(state.route),teacher);}else app.innerHTML='<main id="main" class="fullpage"><p role="status">Memuat ruang belajar…</p></main>';
  try{
    if(!api.token){navigate(`/login/${teacher?'guru':'siswa'}`);return;}
    if(!state.user)state.user=(await api.get('auth/me',{signal:activeRequest.signal})).data;
    if((teacher?'guru':'siswa')!==state.user.role){navigate(`/${state.user.role}/${state.user.role==='guru'?'ringkasan':'beranda'}`);return;}
    if(epoch!==state.epoch)return;
    if(!app.querySelector('.shell'))mountPage(loadingContent(state.route),teacher);
    await refresh();if(epoch!==state.epoch)return;
    if(state.route.split('?')[0]==='/guru/studio'){await studioPage(ctx,html=>{if(epoch===state.epoch)mountPage(html,true);});return;}
    if(/^\/siswa\/tugas\/kerjakan\/\d+$/.test(state.route)){await assignmentRunner(app,ctx,Number(state.route.split('/').at(-1)));return;}
    if(/^\/(guru|siswa)\/(tugas|penilaian-tugas|penilaian-esai|hasil-tugas)(\/|\?|$)/.test(state.route)){await assignmentPage(ctx,html=>{if(epoch===state.epoch)mountPage(html,teacher);});return;}
    if(state.route.startsWith('/guru/formulir/soal')){await questionEditor(ctx,html=>{if(epoch===state.epoch)mountPage(html,true);});return;}
    if(/^\/guru\/soal\/\d+$/.test(state.route.split('?')[0])){await questionDetail(ctx,html=>{if(epoch===state.epoch)mountPage(html,true);});return;}
    const libraryRoute=state.route.split('?')[0];
    if(libraryRoute==='/siswa/materi'||(/^\/(siswa|guru)\/materi\/\d+$/.test(libraryRoute)&&!new URLSearchParams(state.route.split('?')[1]).has('latihan')&&!new URLSearchParams(state.route.split('?')[1]).has('mode'))||libraryRoute==='/guru/formulir/materi'){await materialLibrary(ctx,html=>{if(epoch===state.epoch)mountPage(html,teacher);});return;}
    if(state.route==='/siswa/huruf'){await alphabetPage(app,ctx);return;}
    if(state.route==='/siswa/kerjakan'){await exercisePage(app,ctx);return;}
    if(state.route.startsWith('/guru/formulir/')){await teacherForm(app,ctx);return;}
    if(state.route.split('?')[0]==='/guru/rekaman'){await reviewPage(app,ctx);return;}
    const renderContent=html=>{if(epoch===state.epoch)mountPage(html,teacher);};
    await (teacher?teacherPage:studentPage)(ctx,renderContent);
  }catch(e){if(epoch!==state.epoch)return;if(e.status===401){state.user=null;state.data=null;navigate(`/login/${teacher?'guru':'siswa'}`);return;}const content=`<section class="route-error">${title('Belum dapat membuka halaman','Silakan coba kembali')}${errorHTML(e)}${button('retry','Coba lagi','btn primary')}</section>`;app.innerHTML=state.user?layout(content,teacher):`<main id="main" class="fullpage">${content}${link('/','Kembali ke awal','btn')}</main>`;app.querySelector('[data-action=retry]').onclick=render;}
}
document.addEventListener('click',async e=>{const b=e.target.closest('[data-global]');if(!b)return;if(b.dataset.global==='logout'){modal('Keluar dari akun?',`<p>Data yang tersimpan di server tetap tersedia.</p>${button('logout-confirm','Keluar','btn primary wide')}`);dialog.querySelector('[data-action=logout-confirm]').onclick=async event=>{event.target.disabled=true;event.target.textContent='Keluar…';let message='Anda telah keluar.';try{await api.post('auth/logout');}catch{message='Keluar dari perangkat. Sesi server belum dapat dicabut karena koneksi gagal.';}finally{api.setToken('');state.user=null;state.data=null;dialog.close();navigate('/');notice(message);}};} });
document.addEventListener('click',event=>{const button=event.target.closest('button');if(!button||button.disabled||event.target.closest('.sound-profile'))return;if(button.matches('[data-option]')){soundEffects.play('select');return;}const board=button.closest('.library-study-board[data-result]');if(board&&button.matches('[data-choice]')){soundEffects.play(board.dataset.result==='correct'?'correct':'incorrect');return;}if(button.matches('[data-check],[data-practice-word]')){soundEffects.play('select');return;}if(button.matches('.library-animation-controls button')){soundEffects.play('click');return;}if(state.user?.role==='siswa'&&button.matches('.btn.primary:not([type=submit]):not([data-action=answer]):not([data-complete]):not([data-action=record]):not([data-action=cancel])')&&!button.closest('.data-table,.pagination'))soundEffects.play('click');});
document.addEventListener('click',event=>{if(event.isTrusted&&event.target.closest('button,a'))soundEffects.unlocked=true;},true);
document.querySelector('.skip').addEventListener('click',e=>{e.preventDefault();const main=document.querySelector('#main');if(main){main.tabIndex=-1;main.focus();main.scrollIntoView({block:'start'});}});
window.addEventListener('hashchange',render);
document.addEventListener('click',event=>{if(event.target.closest('.teacher-nav a')&&teacherDrawerOpen){teacherDrawerOpen=false;document.querySelector('.teacher-shell')?.classList.remove('teacher-drawer-open');}const control=event.target.closest('[data-teacher-nav]');if(!control)return;const action=control.dataset.teacherNav;if(action==='collapse'){teacherCollapsed=!teacherCollapsed;localStorage.setItem('bacatepat.teacher.sidebar.collapsed',String(teacherCollapsed));document.querySelector('.teacher-shell')?.classList.toggle('teacher-sidebar-collapsed',teacherCollapsed);control.setAttribute('aria-expanded',String(!teacherCollapsed));control.setAttribute('aria-label',teacherCollapsed?'Perluas sidebar':'Ringkas sidebar');control.title=teacherCollapsed?'Perluas sidebar':'Ringkas sidebar';control.textContent=teacherCollapsed?'›':'‹';}else{teacherDrawerOpen=action==='drawer'?!teacherDrawerOpen:false;document.querySelector('.teacher-shell')?.classList.toggle('teacher-drawer-open',teacherDrawerOpen);document.querySelector('.teacher-drawer-toggle')?.setAttribute('aria-expanded',String(teacherDrawerOpen));document.querySelector('.teacher-drawer-toggle')?.setAttribute('aria-label',teacherDrawerOpen?'Tutup menu guru':'Buka menu guru');}});
document.addEventListener('keydown',event=>{if(event.key==='Escape'&&teacherDrawerOpen){teacherDrawerOpen=false;document.querySelector('.teacher-shell')?.classList.remove('teacher-drawer-open');document.querySelector('.teacher-drawer-toggle')?.focus();}});
window.addEventListener('pagehide',()=>{soundEffects.stop();audio.stop();mic.cancel();});
document.addEventListener('visibilitychange',()=>{document.body.classList.toggle('motion-paused',document.hidden);if(document.hidden){audio.stop();if(mic.state==='recording')mic.stop();}});
document.body.classList.toggle('motion-paused',document.hidden);
await render();
if(cfg)showSignature({app,token:api.token});
