const seenKey='bacatepat.signature.seen';
export const signatureDuration=4800;
export const mix=(a,b,t)=>a+(b-a)*t;
export const phase=(t,a,b)=>{const x=Math.max(0,Math.min(1,(t-a)/(b-a)));return x*x*x*(x*(x*6-15)+10);};
export function bezier(a,b,c,d,t){const s=1-t;return s*s*s*a+3*s*s*t*b+3*s*t*t*c+t*t*t*d;}
export function shouldShowSignature({route,token,seen}) {return route==='/'&&!token&&!seen;}

// One clock drives glyphs, their reading strokes, the original mark, and its landing.
export function paintSignature(ctx,{width:w,height:h,t,logo,target,quiet=false,background='#fbf8f0',ink='#0d514b'}) {
  const portrait=w<700,unit=Math.min(w/(portrait?390:1100),h/650,1.25);
  const cx=w/2,cy=h*(portrait?.44:.46),fold=phase(t,.34,.59);
  const opening=phase(t,.59,.75),landing=phase(t,.77,1);
  const hero=Math.min(346,w-48),mark=mix(132*unit,hero*88/346,opening);
  const origin={x:cx-mark/2-opening*(hero-mark)/2,y:cy-mark*49/88,width:mix(mark*346/88,hero,opening)};
  const end=target||{x:24,y:32,width:174,height:174*98/346};
  const lx=bezier(origin.x,origin.x,end.x,end.x,landing);
  const ly=bezier(origin.y,origin.y-55*unit,end.y,end.y,landing);
  const lw=mix(origin.width,end.width,landing),lh=lw*98/346;
  ctx.clearRect(0,0,w,h);ctx.fillStyle=background;ctx.fillRect(0,0,w,h);
  if(!quiet){
    // The two negative-space fields open onto the already-laid-out destination.
    const aperture=phase(t,.79,.985);
    if(aperture>0){
      ctx.save();ctx.globalCompositeOperation='destination-out';
      for(let side=0;side<2;side++){
        const x=mix(lx+lw*(side?48:24)/346,side?w/2-2:-2,aperture);
        const y=mix(ly+lw*27/346,-2,aperture);
        const rw=mix(lw*16/346,w/2+4,aperture),rh=mix(lw*35/346,h+4,aperture);
        ctx.beginPath();ctx.roundRect(x,y,rw,rh,Math.min(rw/2,28*(1-aperture)));ctx.fill();
      }ctx.restore();
    }
  }
  if(quiet){ctx.drawImage(logo,(w-hero)/2,cy-hero*49/346,hero,hero*98/346);return;}
  if(t<.59){
    ctx.save();ctx.translate(cx,cy);ctx.scale(unit,unit);
    const plate=phase(t,.43,.59),scale=132/88;
    if(plate>0){
      ctx.save();ctx.scale(scale,scale);ctx.fillStyle='#f1b83b';
      ctx.beginPath();ctx.roundRect(-44*plate,-49*plate,88*plate,98*plate,28*plate);ctx.fill();
      ctx.fillStyle='#187164';ctx.beginPath();ctx.roundRect(-44*plate,-49*plate,88*plate,88*plate,28*plate);ctx.fill();ctx.restore();
    }
    const fontsize=portrait?108:174;
    const pairs=portrait?[-127,-63,16,80]:[-260,-153,58,156];
    for(let i=0;i<4;i++){
      const arrive=phase(t,i*.018,.23+i*.018),side=i<2?-1:1,slot=i%2;
      const startX=portrait?pairs[i]+side*35:pairs[i]+side*135;
      const startY=portrait?(i<2?-155:125):(i%2?-92:100);
      const x=bezier(startX,startX-side*90,pairs[i]-side*24,pairs[i],arrive);
      const y=bezier(startY,startY-side*70,-32,0,arrive);
      const sink=phase(t,.37+slot*.018,.57+slot*.018);
      ctx.save();ctx.translate(mix(x,side*18,fold),mix(y,8,fold));
      ctx.rotate((1-arrive)*side*(slot?.24:-.24)+fold*side*.12);
      const s=mix(1.16,1,arrive)*(1-.78*fold);ctx.scale(s,s);
      ctx.beginPath();ctx.rect(-20,-fontsize*1.3,fontsize*1.1,fontsize*1.6*(1-sink));ctx.clip();
      ctx.font=`700 ${fontsize}px Arimo, sans-serif`;ctx.textBaseline='alphabetic';ctx.fillStyle=ink;
      ctx.fillText('baca'[i],0,fontsize*.32);ctx.restore();
    }
    // Reading baselines curl upward into the two white fields of the original mark.
    for(let side=0;side<2;side++){
      const left=side?(portrait?14:54):(portrait?-128:-263);
      const right=left+(portrait?129:218),base=portrait?53:80;
      const outer=side?right:left,inner=side?left:right;
      const s=132/88,ax=(side?20:-20)*s,bx=(side?4:-4)*s;
      const p=(a,b)=>mix(a,b,fold);
      ctx.beginPath();ctx.moveTo(p(outer,ax),p(base,-22*s));
      ctx.quadraticCurveTo(p((left+right)/2,ax),p(base,-16*s),p(inner,bx),p(base,-16*s));
      ctx.lineTo(p(inner,bx),p(base+3,13*s));
      ctx.quadraticCurveTo(p(outer,ax),p(base+3,13*s),p(outer,ax),p(base,-2*s));ctx.closePath();
      const tone=phase(t,.44,.56);
      ctx.fillStyle=`rgb(${mix(23,251,tone)},${mix(111,248,tone)},${mix(99,240,tone)})`;
      ctx.save();ctx.globalAlpha=phase(t,.1,.22);ctx.fill();ctx.restore();
    }
    const seed=phase(t,.49,.59);
    if(seed>0){ctx.fillStyle='#f1b83b';ctx.beginPath();ctx.arc(0,28.5,6.5*seed,0,Math.PI*2);ctx.fill();}
    ctx.restore();
  }
  if(t>=.59){
    ctx.save();const reveal=mix(88,346,opening)/346;
    ctx.beginPath();ctx.rect(lx,ly,lw*reveal,lh);ctx.clip();ctx.drawImage(logo,lx,ly,lw,lh);ctx.restore();
  }
  const caption=phase(t,.68,.74)*(1-phase(t,.78,.85));
  if(caption>0){ctx.save();ctx.globalAlpha=caption;ctx.fillStyle=ink;ctx.font='18px Arimo, sans-serif';ctx.textAlign='center';ctx.fillText('Setiap huruf, sebuah awal.',cx,cy+92*unit);ctx.restore();}
  return {x:lx,y:ly,width:lw,height:lh};
}

export function showSignature({app,token}) {
  let seen=false;
  try {seen=sessionStorage.getItem(seenKey)==='1';} catch {return ()=>{};}
  if(!shouldShowSignature({route:location.hash.slice(1)||'/',token,seen}))return ()=>{};
  const destination=app.querySelector('.welcome .brand');if(!destination)return ()=>{};
  try {sessionStorage.setItem(seenKey,'1');} catch {return ()=>{};}
  const reduced=matchMedia('(prefers-reduced-motion: reduce)');
  const quiet=reduced.matches||document.body.classList.contains('reduced-motion');
  const overlay=document.createElement('section');overlay.className=`signature${quiet?' signature-quiet':''}`;
  overlay.setAttribute('role','dialog');overlay.setAttribute('aria-modal','true');
  overlay.setAttribute('aria-label','Selamat datang di BACATEPAT. Setiap huruf, sebuah awal.');
  overlay.innerHTML='<canvas aria-hidden="true"></canvas><button class="signature-skip" type="button">Lewati <svg viewBox="0 0 24 24" aria-hidden="true"><path d="M5 12h14m-5-5 5 5-5 5"/></svg></button>';
  const canvas=overlay.querySelector('canvas'),ctx=canvas.getContext('2d');if(!ctx)return ()=>{};
  const previousFocus=document.activeElement,navSkip=document.querySelector('.skip');
  const previousInert=app.inert,previousSkipInert=navSkip?.inert,visibility=destination.style.visibility;
  app.inert=true;if(navSkip)navSkip.inert=true;destination.style.visibility='hidden';
  document.body.append(overlay);document.body.classList.add('signature-open');
  const logo=new Image();let finished=false,frame=0,timer,start,width,height,target;
  const finish=()=>{
    if(finished)return;finished=true;clearTimeout(timer);cancelAnimationFrame(frame);logo.onload=null;logo.onerror=null;
    document.removeEventListener('visibilitychange',onHidden);
    window.removeEventListener('hashchange',finish);window.removeEventListener('pagehide',finish);
    window.removeEventListener('resize',resize);reduced.removeEventListener('change',finish);
    overlay.remove();app.inert=previousInert;if(navSkip)navSkip.inert=previousSkipInert;
    destination.style.visibility=visibility;document.body.classList.remove('signature-open');
    if(!document.hidden){const next=previousFocus!==document.body&&previousFocus?.isConnected?previousFocus:app.querySelector('#main');if(next){if(next.id==='main')next.tabIndex=-1;next.focus({preventScroll:true});}}
  };
  const onHidden=()=>{if(document.hidden)finish();};
  const resize=()=>{
    width=innerWidth;height=innerHeight;const dpr=Math.min(devicePixelRatio||1,2);
    canvas.width=Math.round(width*dpr);canvas.height=Math.round(height*dpr);ctx.setTransform(dpr,0,0,dpr,0,0);
    target=destination.getBoundingClientRect();
  };
  const tick=now=>{
    if(finished)return;start??=now;const t=Math.min(1,(now-start)/(quiet?650:signatureDuration));
    if((quiet||t>=.59)&&!logo.naturalWidth){if(quiet&&t<.5){frame=requestAnimationFrame(tick);return;}finish();return;}
    try{paintSignature(ctx,{width,height,t,logo,target,quiet,background:getComputedStyle(document.documentElement).backgroundColor,ink:document.documentElement.dataset.theme==='dark'?getComputedStyle(document.documentElement).getPropertyValue('--theme-text'):'#0d514b'});}catch{finish();return;}
    if(t>=1){finish();return;}frame=requestAnimationFrame(tick);
  };
  overlay.addEventListener('keydown',event=>{
    if(event.key==='Escape'){event.preventDefault();finish();}
    if(event.key==='Tab'){event.preventDefault();overlay.querySelector('button').focus();}
  });
  overlay.querySelector('button').onclick=finish;
  document.addEventListener('visibilitychange',onHidden);
  window.addEventListener('hashchange',finish);window.addEventListener('pagehide',finish);
  window.addEventListener('resize',resize);reduced.addEventListener('change',finish);
  overlay.querySelector('button').focus({preventScroll:true});resize();ctx.fillStyle=getComputedStyle(document.documentElement).backgroundColor;ctx.fillRect(0,0,width,height);
  logo.onload=()=>{if(!finished)resize();};
  logo.onerror=finish;logo.src=destination.currentSrc||destination.src||destination.querySelector(document.documentElement.dataset.theme==='dark'?'.brand-dark':'.brand-light')?.src;
  frame=requestAnimationFrame(tick);
  timer=setTimeout(finish,quiet?900:5000);
  return finish;
}
