import {audioPreferences} from './audio-preferences.js';
import {escape as esc} from './ui.js';
import {vocabularyIllustration} from './material-library.js';
import {motionReduced} from './motion-preferences.js';

const labels={huruf:'Huruf',suku_kata:'Suku Kata',kata:'Kata',kalimat:'Kalimat'};
const controllers=new Set();
export function stopMaterialAnimations(){for(const stop of [...controllers])stop();}
export function illustrationForStep(steps,index){
  for(let i=index;i>=0;i--)if(steps[i]?.illustration)return String(steps[i].illustration);
  return '';
}
export function animationBlock(block){
  const steps=Array.isArray(block.steps)?block.steps:[];
  if(!labels[block.animation_type]||!steps.length)return '';
  return `<section class="library-animation" data-learning-animation aria-label="Animasi Pembelajaran"><div class="library-animation-heading"><div><p class="library-stage-label">Animasi Pembelajaran</p><h3>${esc(block.keterangan||labels[block.animation_type])}</h3></div><button type="button" class="btn outline" data-expand aria-label="Perbesar animasi">Perbesar</button></div><div class="library-animation-scene" aria-live="polite"></div><p class="library-animation-caption"></p><p class="library-animation-audio-status" role="status"></p><div class="library-animation-controls"><button type="button" class="btn outline" data-prev aria-label="Langkah sebelumnya">←</button><button type="button" class="btn primary" data-play aria-pressed="false">Putar</button><button type="button" class="btn outline" data-next aria-label="Langkah berikutnya">→</button><button type="button" class="btn outline" data-replay>Ulangi</button><span class="library-animation-progress" role="status"></span></div></section>`;
}
export function bindMaterialAnimations(root,blocks,ctx,materialId=null){
  const entries=blocks.filter(b=>b.jenis==='animation'&&labels[b.animation_type]&&Array.isArray(b.steps)&&b.steps.length);
  root.querySelectorAll('[data-learning-animation]').forEach((el,index)=>{
    const steps=entries[index]?.steps;if(!steps)return;
    const scene=el.querySelector('.library-animation-scene'),caption=el.querySelector('.library-animation-caption');
    const playButton=el.querySelector('[data-play]'),expandButton=el.querySelector('[data-expand]');
    let position=0,timer=null,playing=false,audioActive=false,audioLoading=false,audioKey='',audioTicket=0,audioRequest=null,placeholder=null,remaining=0,deadline=0;
    const interval=()=>Math.max(1200,2600/audioPreferences.speed);
    const draw=()=>{
      const step=steps[position],parts=Array.isArray(step.parts)?step.parts:[];
      let disclosure=el.querySelector('[data-animation-ai-disclosure]');
      if(!disclosure){disclosure=document.createElement('small');disclosure.className='library-animation-ai-disclosure';disclosure.dataset.animationAiDisclosure='';disclosure.append(document.createTextNode('Audio dihasilkan menggunakan teknologi AI. '));const attribution=document.createElement('a');attribution.href='https://huggingface.co/Supertone/supertonic-3/blob/aafc6e32416a594460b32413efc49d7fe4ce6d46/LICENSE';attribution.target='_blank';attribution.rel='noopener noreferrer';attribution.textContent='Supertonic 3 · OpenRAIL-M';disclosure.append(attribution);el.querySelector('.library-animation-controls')?.before(disclosure);}
      disclosure.hidden=step.audio_ref?.provider!=='supertonic-3';
      const illustration=illustrationForStep(steps,position);
      const art=illustration==='apel'?'<img class="library-word-art" src="/assets/images/reference/apple.png" alt="Apel">':illustration?vocabularyIllustration(illustration):'';
      scene.innerHTML=`${art?`<span class="library-animation-art" data-illustration="${esc(illustration)}">${art}</span>`:''}${parts.map((part,i)=>`<span class="library-animation-part${i===Number(step.focus)?' is-focused':''}" ${i===Number(step.focus)?'aria-current="step"':''}>${esc(String(part))}</span>`).join('<span class="library-animation-join" aria-hidden="true">→</span>')}`;
      caption.textContent=String(step.caption||'');
      el.querySelector('.library-animation-progress').textContent=`Langkah ${position+1} dari ${steps.length}`;
      el.querySelector('[data-prev]').disabled=position===0;
      el.querySelector('[data-next]').disabled=position===steps.length-1;
      playButton.textContent=playing?'Jeda':'Putar';playButton.setAttribute('aria-pressed',String(playing));
      el.classList.toggle('is-playing',playing);
    };
    const playAudio=async()=>{
      const step=steps[position]||{},stepPosition=position,ticket=++audioTicket;
      audioRequest?.abort();audioRequest=null;if(audioActive)ctx?.audio?.stop();
      audioActive=false;audioLoading=false;audioKey='';
      const status=el.querySelector('.library-animation-audio-status');status.textContent='';
      const current=()=>ticket===audioTicket&&stepPosition===position&&el.isConnected;
      const path=step.audio_path,ref=step.audio_ref;
      const validAsset=/^assets\/audio\/alphabet\/(letters|words)\/[a-z]\.mp3$/.test(path||'');
      if(ref?.provider==='supertonic-3'&&/^[a-f0-9]{64}$/.test(ref.hash||'')&&Number.isInteger(Number(materialId))&&Number(materialId)>0&&ctx?.api){
        const route=`learning-audio/material/${Number(materialId)}/animation?ref=${encodeURIComponent(ref.hash)}`;
        const controller=new AbortController();audioRequest=controller;audioKey=`animation:${ref.hash}`;audioLoading=true;
        try{
          const result=await ctx.api.get(route,{signal:controller.signal});
          if(!current())return;
          if(result?.data?.status==='ready'&&result.data.version===ref.hash){
            const blob=await ctx.api.get(`${route}&file=1&version=${encodeURIComponent(ref.hash)}`,{blob:true,signal:controller.signal});
            if(!current())return;
            if(!(blob instanceof Blob)||!blob.size)throw new Error('Audio langkah kosong.');
            const url=URL.createObjectURL(blob),key=audioKey;audioActive=true;
            await ctx.audio.play(url,key);
            if(current()&&ctx.audio.key===key&&ctx.audio.player?.src===url)ctx.audio.url=url;else URL.revokeObjectURL(url);
            if(current()&&ctx.audio.key===key&&ctx.audio.state==='error')status.textContent=ctx.audio.error||'Audio langkah belum dapat diputar.';
            return;
          }
          status.textContent=result?.data?.status==='pending'?'Audio langkah sedang disiapkan. Kamu tetap bisa membaca.':'Audio langkah belum tersedia. Kamu tetap bisa membaca.';
        }catch(error){if(!current())return;status.textContent=error?.name==='AbortError'?'':'Audio langkah belum dapat dimuat. Kamu tetap bisa membaca.';}
        finally{if(ticket===audioTicket){audioLoading=false;audioRequest=null;}}
      }
      if(validAsset){
        if(ref?.provider==='supertonic-3')status.textContent='Audio langkah online belum tersedia; memakai audio lokal.';
        const key=`animation:${path}`;audioKey=key;audioActive=true;audioLoading=true;
        await ctx?.audio?.play(`/${path}`,key);
        if(current()&&ctx?.audio?.key===key&&ctx.audio.state==='error')status.textContent=ctx.audio.error||'Audio langkah belum dapat diputar.';
        if(ticket===audioTicket)audioLoading=false;
      }
    };
    const closeExpanded=()=>{
      if(!placeholder)return;
      placeholder.replaceWith(el);placeholder=null;el.classList.remove('is-expanded');
      expandButton.textContent='Perbesar';expandButton.setAttribute('aria-label','Perbesar animasi');
      document.body.classList.remove('library-animation-open');document.removeEventListener('keydown',onKey);expandButton.focus();
    };
    const stop=()=>{
      audioTicket++;audioRequest?.abort();audioRequest=null;audioLoading=false;
      clearTimeout(timer);timer=null;remaining=0;
      if(audioActive)ctx?.audio?.stop();audioActive=false;playing=false;
      closeExpanded();if(el.isConnected)draw();controllers.delete(stop);
    };
    const schedule=(delay=interval())=>{
      if(!playing)return;
      clearTimeout(timer);remaining=delay;deadline=Date.now()+delay;
      timer=setTimeout(()=>{
        timer=null;
        if(!el.isConnected){stop();return;}
        if(audioLoading||(audioActive&&['loading','playing'].includes(ctx?.audio?.state)&&ctx.audio.key===audioKey)){schedule(300);return;}
        if(position>=steps.length-1){playing=false;remaining=0;if(audioActive)ctx?.audio?.stop();audioActive=false;draw();return;}
        position++;draw();playAudio();schedule();
      },delay);
    };
    const pause=()=>{
      audioTicket++;audioRequest?.abort();audioRequest=null;audioLoading=false;
      remaining=Math.max(1,deadline-Date.now());clearTimeout(timer);timer=null;
      if(audioActive&&ctx?.audio?.player){ctx.audio.player.pause();ctx.audio.update('paused');}
      playing=false;draw();
    };
    const onKey=e=>{if(e.key==='Escape'&&placeholder){e.preventDefault();closeExpanded();}};
    el.addEventListener('click',e=>{
      const button=e.target.closest('button');if(!button)return;
      if(button.matches('[data-expand]')){
        if(placeholder){closeExpanded();return;}
        placeholder=document.createElement('span');placeholder.className='library-animation-placeholder';
        el.before(placeholder);document.body.append(el);el.classList.add('is-expanded');
        document.body.classList.add('library-animation-open');document.addEventListener('keydown',onKey);
        expandButton.textContent='Perkecil';expandButton.setAttribute('aria-label','Perkecil animasi');expandButton.focus();return;
      }
      if(button.matches('[data-play]')){
        if(playing){pause();return;}
        for(const other of [...controllers])if(other!==stop)other();
        playing=true;controllers.add(stop);draw();
        if(remaining&&audioActive&&ctx?.audio?.player){ctx.audio.player.play().catch(()=>{void playAudio();});ctx.audio.update('playing');}
        else if(!remaining){playAudio();if(!motionReduced()){scene.classList.remove('is-entering');void scene.offsetWidth;scene.classList.add('is-entering');}}
        schedule(remaining||Math.min(850,interval()));return;
      }
      audioTicket++;audioRequest?.abort();audioRequest=null;audioLoading=false;
      clearTimeout(timer);timer=null;remaining=0;playing=false;
      if(audioActive)ctx?.audio?.stop();audioActive=false;
      if(button.matches('[data-prev]'))position=Math.max(0,position-1);
      if(button.matches('[data-next]'))position=Math.min(steps.length-1,position+1);
      if(button.matches('[data-replay]'))position=0;
      draw();playAudio();
    });
    draw();controllers.add(stop);
  });
  const dialog=root.closest('dialog');
  if(dialog){const observer=new MutationObserver(()=>{if(!dialog.open){stopMaterialAnimations();observer.disconnect();}});observer.observe(dialog,{attributes:true,attributeFilter:['open']});}
}
