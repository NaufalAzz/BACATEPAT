const world = document.createElement('div');
world.className = 'living-world';
world.setAttribute('aria-hidden', 'true');
world.innerHTML = `<div class="living-world__sky"><span class="living-world__air living-world__air--left"></span><span class="living-world__air living-world__air--right"></span><span class="living-world__sun"></span><span class="living-world__moon"></span><span class="living-world__day"><span class="living-world__cloud living-world__cloud--one"></span><span class="living-world__cloud living-world__cloud--two"></span></span><span class="living-world__night"><span class="living-world__star living-world__star--one"></span><span class="living-world__star living-world__star--two"></span><span class="living-world__star living-world__star--three"></span></span><span class="living-world__particle living-world__particle--one"></span><span class="living-world__particle living-world__particle--two"></span><span class="living-world__particle living-world__particle--three"></span></div><svg class="living-world__land" viewBox="0 0 1440 430" preserveAspectRatio="none" focusable="false"><path class="living-world__hill living-world__hill--far" d="M0 260C220 155 335 180 525 252S888 365 1105 246 1330 169 1440 190V430H0Z"/><path class="living-world__hill living-world__hill--near" d="M0 318C240 234 395 356 645 321S1098 214 1440 328V430H0Z"/></svg>`;
document.body.insertBefore(world, document.querySelector('#app'));

function variant() {
  const route = location.hash.slice(1).split('?')[0];
  let mode = 'quiet';
  if (/^\/siswa\/(beranda|$)/.test(route)) mode = 'home';
  else if (route === '/siswa/materi') mode = 'library';
  else if (/^\/siswa\/materi\//.test(route)) mode = 'reader';
  else if (/^\/siswa\/(latihan|kemajuan)/.test(route)) mode = 'learn';
  else if (/^\/siswa\/(kerjakan|diagnostik|tugas\/kerjakan)/.test(route)) mode = 'focus';
  else if (/^\/siswa\/baca-suara/.test(route)) mode = 'record';
  else if (route === '/' || route.startsWith('/login/')) mode = 'entry';
  if (route === '/siswa/kerjakan') {
    const result = document.querySelector('#app .exercise-complete');
    if (result) mode = result.classList.contains('result-excellent') ? 'result-excellent' : 'result-quiet';
  }
  world.dataset.scene = route.startsWith('/guru') ? 'teacher' : mode;
}
window.addEventListener('hashchange', variant);
new MutationObserver(variant).observe(document.querySelector('#app'), {childList:true});
document.addEventListener('visibilitychange', () => { world.classList.toggle('is-paused', document.hidden); });
variant();
