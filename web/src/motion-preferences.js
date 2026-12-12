export function motionReduced(){
  return document.body.classList.contains('reduced-motion') ||
    (typeof matchMedia==='function' && matchMedia('(prefers-reduced-motion: reduce)').matches);
}

export function setReducedMotion(enabled){
  document.body.classList.toggle('reduced-motion',enabled);
  try{sessionStorage.setItem('bacatepat.reduced-motion',String(enabled));}catch{}
  window.dispatchEvent(new CustomEvent('bacatepat:motionchange',{detail:{reduced:motionReduced()}}));
}
