export const audioSpeeds=[0.5,0.75,1,1.25,1.5];
export class AudioPreferences extends EventTarget{
  constructor(storage){super();this.storage=storage;this.volume=1;this.speed=1;this.muted=false;this.autoReadQuestions=true;this.error='';try{this.apply(JSON.parse(storage?.getItem('bacatepat.audio.v1')||'{}'),false);}catch{}}
  get effectiveVolume(){return this.muted?0:this.volume;}
  apply(value={},save=true){
    if(typeof value.volume==='number'&&Number.isFinite(value.volume))this.volume=Math.max(0,Math.min(1,value.volume));
    if(audioSpeeds.includes(value.speed))this.speed=value.speed;
    if(typeof value.muted==='boolean')this.muted=value.muted;
    if(typeof value.autoReadQuestions==='boolean')this.autoReadQuestions=value.autoReadQuestions;
    if(save){try{this.storage?.setItem('bacatepat.audio.v1',JSON.stringify({volume:this.volume,speed:this.speed,muted:this.muted,autoReadQuestions:this.autoReadQuestions}));this.error='';}catch{this.error='Pengaturan belum tersimpan. Berlaku sementara di halaman ini.';}}
    this.dispatchEvent(new Event('change'));
  }
  toggleMute(){this.apply(this.effectiveVolume===0?{muted:false,volume:this.volume||1}:{muted:true});}
  reset(){this.apply({volume:1,speed:1,muted:false,autoReadQuestions:true});}
}
let storage;try{storage=globalThis.localStorage;}catch{}
export const audioPreferences=new AudioPreferences(storage);
