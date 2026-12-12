export function installStickyHeader(view=window,body=document.body){
  let scrolled;
  const sync=()=>{
    const next=view.scrollY>1;
    if(next===scrolled)return;
    scrolled=next;
    body.classList.toggle('header-scrolled',next);
  };
  view.addEventListener('scroll',sync,{passive:true});
  sync();
  return ()=>view.removeEventListener('scroll',sync);
}
