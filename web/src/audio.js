import {audioPreferences} from './audio-preferences.js';
export class LocalAudio extends EventTarget {
  constructor(factory=()=>new Audio()){super();this.factory=factory;this.player=null;this.serial=0;this.state='idle';this.key='';this.url=null;audioPreferences.addEventListener('change',()=>this.applyPreferences());}
  applyPreferences(){if(!this.player)return;const original=this.key==='microphone'||String(this.key).startsWith('recording:');this.player.volume=original?1:audioPreferences.effectiveVolume;this.player.defaultPlaybackRate=original?1:audioPreferences.speed;this.player.playbackRate=this.player.defaultPlaybackRate;}
  update(state,error=''){this.state=state;this.error=error;this.dispatchEvent(new Event('change'));}
  stop(){this.serial++;this.request?.abort();this.request=null;if(this.player){this.player.pause();this.player.removeAttribute('src');this.player.load();this.player=null;}if(this.url){URL.revokeObjectURL(this.url);this.url=null;}this.update('idle');}
  async play(src,key=src){this.stop();const id=this.serial;this.key=key;const p=this.factory();this.player=p;p.preload='metadata';p.src=src;this.applyPreferences();this.update('loading');
    p.onended=()=>{if(id===this.serial)this.update('replay');};
    p.onplay=()=>{if(id===this.serial)this.update('playing');};
    p.onpause=()=>{if(id===this.serial&&p.currentTime>0&&!p.ended)this.update('paused');};
    p.onerror=()=>{if(id===this.serial)this.update('error',`Audio gagal dimuat (kode ${p.error?.code||'tidak diketahui'}). Coba ulang.`);};
    try{await p.play();if(id===this.serial)this.update('playing');}catch(e){if(id===this.serial)this.update('error',e.name==='NotAllowedError'?'Tekan tombol untuk memutar audio.':p.error?.code?`Audio gagal dimuat (kode ${p.error.code}). Coba ulang.`:`Audio tidak dapat diputar: ${e.message}`);}
  }
  async privateRecording(api,id){this.stop();const ticket=this.serial;this.request=new AbortController();this.key=`recording:${id}`;this.update('loading');try{const b=await api.get(`guru/rekaman/${id}/audio`,{blob:true,signal:this.request.signal});if(ticket!==this.serial)return;const url=URL.createObjectURL(b);await this.play(url,`recording:${id}`);this.url=url;}catch(e){if(ticket===this.serial)this.update('error',e.message);}}
}
export function wavBlob(chunks,sampleRate){
  const length=chunks.reduce((n,c)=>n+c.length,0), buffer=new ArrayBuffer(44+length*2),v=new DataView(buffer);
  const s=(offset,text)=>[...text].forEach((c,i)=>v.setUint8(offset+i,c.charCodeAt(0)));
  s(0,'RIFF');v.setUint32(4,36+length*2,true);s(8,'WAVE');s(12,'fmt ');v.setUint32(16,16,true);v.setUint16(20,1,true);v.setUint16(22,1,true);v.setUint32(24,sampleRate,true);v.setUint32(28,sampleRate*2,true);v.setUint16(32,2,true);v.setUint16(34,16,true);s(36,'data');v.setUint32(40,length*2,true);
  let i=44;for(const c of chunks)for(const n of c){const x=Math.max(-1,Math.min(1,n));v.setInt16(i,x<0?x*32768:x*32767,true);i+=2;}return new Blob([buffer],{type:'audio/wav'});
}
export function microphoneLevel(samples){
  if(!samples?.length)return 0;
  let power=0,count=0;
  for(let i=0;i<samples.length;i+=16){power+=samples[i]*samples[i];count++;}
  return Math.min(1,Math.sqrt(power/count)*6);
}
export class Microphone extends EventTarget {
  constructor(audio){super();this.audio=audio;this.state='idle';this.seconds=0;this.level=0;this.ticket=0;this.blob=null;}
  change(state,error=''){this.state=state;this.error=error;this.dispatchEvent(new Event('change'));}
  async start(){this.cancel();const ticket=this.ticket;this.audio.stop();if(this.beforeCapture){await this.beforeCapture();if(ticket!==this.ticket)return;}this.change('loading');
    try{if(!navigator.mediaDevices?.getUserMedia)throw Error('Mikrofon memerlukan HTTPS atau localhost dan browser yang mendukung.');const stream=await navigator.mediaDevices.getUserMedia({audio:{channelCount:1,echoCancellation:true,noiseSuppression:true}});if(ticket!==this.ticket){stream.getTracks().forEach(t=>t.stop());return;}
      this.stream=stream;let context;try{context=new AudioContext({sampleRate:16000});}catch{context=new AudioContext();}this.context=context;await context.resume();if(ticket!==this.ticket){context.close().catch(()=>{});stream.getTracks().forEach(t=>t.stop());return;}
      this.source=this.context.createMediaStreamSource(stream);this.processor=this.context.createScriptProcessor(4096,1,1);this.chunks=[];this.sampleRate=this.context.sampleRate;this.sampleCount=0;
      this.processor.onaudioprocess=e=>{if(this.state!=='recording')return;const chunk=new Float32Array(e.inputBuffer.getChannelData(0));this.chunks.push(chunk);this.level=.6*this.level+.4*microphoneLevel(chunk);this.sampleCount+=chunk.length;this.seconds=this.sampleCount/this.sampleRate;this.dispatchEvent(new Event('change'));if(this.seconds>=59)this.stop();};
      this.source.connect(this.processor);this.processor.connect(this.context.destination);stream.getTracks().forEach(t=>t.onended=()=>{if(this.state==='recording')this.stop();});this.change('recording');
    }catch(e){if(ticket===this.ticket){this.dispose();this.change('error',e.name==='NotAllowedError'?'Izin mikrofon ditolak. Izinkan melalui pengaturan browser lalu coba lagi.':e.name==='NotFoundError'?'Mikrofon tidak tersedia.':e.message);}}
  }
  stop(){if(this.state!=='recording')return;this.blob=wavBlob(resample(this.chunks,this.sampleRate,16000),16000);this.dispose();if(this.seconds<1||!this.chunks.length){this.blob=null;this.change('error','Rekam setidaknya satu detik, lalu coba lagi.');}else this.change('ready');}
  dispose(){if(this.processor){this.processor.onaudioprocess=null;this.processor.disconnect();}this.source?.disconnect();this.stream?.getTracks().forEach(t=>{t.onended=null;t.stop();});this.context?.close().catch(()=>{});this.processor=this.source=this.stream=this.context=null;this.level=0;}
  cancel(){this.ticket++;this.dispose();this.audio.stop();this.blob=null;this.chunks=[];this.sampleCount=0;this.seconds=0;this.change('idle');}
  replay(){if(this.blob){const u=URL.createObjectURL(this.blob);this.audio.play(u,'microphone');this.audio.url=u;}}
}
export function resample(chunks,from,to){if(from===to)return chunks;const source=new Float32Array(chunks.reduce((n,c)=>n+c.length,0));let offset=0;for(const c of chunks){source.set(c,offset);offset+=c.length;}const target=new Float32Array(Math.floor(source.length*to/from));for(let i=0;i<target.length;i++){const p=i*from/to,j=Math.floor(p),t=p-j;target[i]=(source[j]||0)*(1-t)+(source[Math.min(j+1,source.length-1)]||0)*t;}return [target];}
