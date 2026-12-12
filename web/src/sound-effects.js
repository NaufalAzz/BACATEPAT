const defaults=Object.freeze({enabled:true,volume:40,interaction:true,feedback:true,celebration:true,notification:true});
const groups={click:'interaction',select:'interaction',correct:'feedback',incorrect:'feedback',exercise:'celebration',material:'celebration',achievement:'celebration',save:'notification',notification:'notification',error:'notification',recordStart:'interaction',recordStop:'interaction'};
const priority={click:1,select:2,notification:3,recordStart:4,recordStop:4,incorrect:5,correct:5,save:6,error:7,exercise:8,material:8,achievement:9};
const storageKey='bacatepat.sound-effects.v1';
function read(storage){try{const value=JSON.parse(storage?.getItem(storageKey)||'{}');return {...defaults,...Object.fromEntries(Object.keys(defaults).filter(key=>typeof value[key]===typeof defaults[key]).map(key=>[key,value[key]])),volume:typeof value.volume==='number'&&Number.isFinite(value.volume)?Math.max(0,Math.min(100,value.volume)):defaults.volume};}catch{return {...defaults};}}
export class SoundEffects extends EventTarget {
  constructor({createAudio=url=>new Audio(url),mediaActive=()=>false,storage=globalThis.localStorage}={}){super();this.createAudio=createAudio;this.mediaActive=mediaActive;this.storage=storage;this.settings=read(storage);this.current=null;this.currentKind='';this.last=new Map();this.unlocked=false;}
  set(patch){this.settings={...this.settings,...patch};this.settings.volume=Math.max(0,Math.min(100,Number(this.settings.volume)||0));try{this.storage?.setItem(storageKey,JSON.stringify(this.settings));}catch{}if(!this.settings.enabled||this.settings.volume===0||(this.currentKind&&!this.settings[groups[this.currentKind]]))this.stop();else if(this.current)this.current.volume=this.settings.volume/100;this.dispatchEvent(new Event('change'));}
  reset(){this.set(defaults);}
  stop(){const current=this.current;this.current=null;this.currentKind='';if(current){current.pause();current.onended=null;current.onerror=null;current.removeAttribute?.('src');}}
  play(kind,{preview=false,awaitEnd=false}={}){if(!groups[kind]||!this.settings.enabled||!this.settings[groups[kind]]||this.settings.volume===0||this.mediaActive())return Promise.resolve(false);
    const now=Date.now();if(!preview&&now-(this.last.get(kind)||0)<180)return Promise.resolve(false);
    if(this.current&&priority[kind]<priority[this.currentKind])return Promise.resolve(false);
    this.stop();this.last.set(kind,now);
    const player=this.createAudio(new URL(`./sfx/${kind}.wav`,import.meta.url).href);this.current=player;this.currentKind=kind;player.preload='auto';player.volume=this.settings.volume/100;
    return new Promise(resolve=>{let settled=false;const finish=ok=>{if(settled)return;settled=true;if(this.current===player)this.stop();resolve(ok);};player.onended=()=>finish(true);player.onerror=()=>finish(false);let result;try{result=player.play();}catch{finish(false);return;}Promise.resolve(result).then(()=>{this.unlocked=true;if(!awaitEnd)resolve(true);}).catch(()=>finish(false));if(awaitEnd)setTimeout(()=>finish(false),850);});
  }
  event(kind){if(this.unlocked)return this.play(kind);return Promise.resolve(false);}
}
