import test from 'node:test';
import assert from 'node:assert/strict';
import {LocalAudio,wavBlob,Microphone,resample,microphoneLevel} from '../src/audio.js';
import {Api,ApiError} from '../src/api.js';
import {escape,submitButton} from '../src/ui.js';
import {materialPractice} from '../src/teacher.js';
import {stimulusClip} from '../src/student.js';

test('latihan hanya menawarkan bunyi untuk huruf dan kata dalam katalog', () => {
  assert.deepEqual(stimulusClip(' A '), ['letters','a']);
  assert.deepEqual(stimulusClip('Buku'), ['words','b']);
  assert.equal(stimulusClip('meja'), null);
  assert.equal(stimulusClip(null), null);
  assert.deepEqual(stimulusClip(null, 'audio/alphabet/words/b.mp3'), ['words','b']);
  assert.equal(stimulusClip(null, '../private.mp3'), null);
});

test('detail materi menghitung hanya soal latihan terkait yang siap', () => {
  const material = {id:1, aspect_code:'kata', level:1, status:'active'};
  const q = {id:7, material_id:1, aspect_code:'kata', level:1, usage_scope:'practice', review_status:'approved', question_type:'oral_reading', target_text:'meja'};
  const html = materialPractice(material, [q, {...q,id:8,review_status:'draft'}, {...q,id:9,usage_scope:'diagnostic'}, {...q,id:10,material_id:2}]);
  assert.match(html,/1 dari 2 soal siap/);
  assert.match(html,/Target bacaan: meja/);
  assert.match(html,/data-id="8"/);
});
import {config} from '../tool/build.mjs';
import {shouldShowSignature,paintSignature} from '../src/welcome-motion.js';
test('final signature frame lands on measured destination without a spatial jump',()=>{
  const context=new Proxy({},{get:()=>()=>{},set:()=>true});
  const target={x:804,y:48,width:174,height:174*98/346};
  const draw=t=>paintSignature(context,{width:1440,height:900,t,logo:{},target});
  assert.deepEqual(draw(1),target);
  const before=draw(.999);
  assert.ok(Math.abs(before.x-target.x)<.01&&Math.abs(before.y-target.y)<.01);
  const portrait={x:108,y:420,width:174,height:174*98/346};
  assert.deepEqual(paintSignature(context,{width:390,height:844,t:1,logo:{},target:portrait}),portrait);
});
test('signature only intercepts first unauthenticated root entry',()=>{
  assert.equal(shouldShowSignature({route:'/',token:'',seen:false}),true);
  for(const route of ['/login/siswa','/siswa/huruf','/guru/rekaman'])assert.equal(shouldShowSignature({route,token:'',seen:false}),false);
  assert.equal(shouldShowSignature({route:'/',token:'session',seen:false}),false);
  assert.equal(shouldShowSignature({route:'/',token:'',seen:true}),false);
});
class Player {constructor(){this.paused=true;this.attrs={};}play(){this.paused=false;return Promise.resolve();}pause(){this.paused=true;}removeAttribute(){}load(){}}

test('play rejection preserves decoder error after media error event',async()=>{const p=new Player();p.play=()=>{p.error={code:4};p.onerror();return Promise.reject(new Error('No supported source'));};const a=new LocalAudio(()=>p);await a.play('/missing.mp3');assert.equal(a.state,'error');assert.match(a.error,/kode 4/);a.stop();assert.equal(a.state,'idle');});
test('only latest audio remains active after rapid clicks',async()=>{const players=[],audio=new LocalAudio(()=>{const p=new Player();players.push(p);return p;});await Promise.all(Array.from({length:26},(_,i)=>audio.play(`/${i}.mp3`)));assert.equal(players.filter(p=>!p.paused).length,1);assert.equal(audio.state,'playing');audio.stop();assert.equal(players.filter(p=>!p.paused).length,0);});
test('stale play promise cannot overwrite current state',async()=>{let resolve;const audio=new LocalAudio(()=>Object.assign(new Player(),{play:()=>new Promise(r=>resolve=r)}));const p=audio.play('/a.mp3');audio.stop();resolve();await p;assert.equal(audio.state,'idle');});
test('media error includes decoder code and replay can recover',async()=>{const a=new LocalAudio(()=>new Player());await a.play('/missing.mp3');a.player.error={code:4};a.player.onerror();assert.equal(a.state,'error');assert.match(a.error,/4/);await a.play('/b.mp3');a.player.onended();assert.equal(a.state,'replay');});
test('WAV is actual PCM mono with correct duration and bounded samples',async()=>{const b=wavBlob([new Float32Array([2,-2,...Array(15998).fill(.25)])],16000);const v=new DataView(await b.arrayBuffer());assert.equal(b.type,'audio/wav');assert.equal(b.size,32044);assert.equal(v.getUint32(24,true),16000);assert.equal(v.getUint16(22,true),1);assert.equal(v.getInt16(44,true),32767);assert.equal(v.getInt16(46,true),-32768);assert.equal(v.getUint32(40,true),32000);});
test('recording cancel discards bytes and stops playback',()=>{const a=new LocalAudio(()=>new Player()),m=new Microphone(a);m.blob=new Blob(['recording']);m.cancel();assert.equal(m.blob,null);assert.equal(m.state,'idle');});
test('HTML escaping prevents stored script injection',()=>{assert.equal(escape('<img src=x onerror="x">'),'&lt;img src=x onerror=&quot;x&quot;&gt;');});
test('production rejects missing URL, localhost and HTTP',()=>{assert.throws(()=>config({APP_ENV:'production'}));assert.throws(()=>config({APP_ENV:'production',PUBLIC_API_BASE:'http://localhost/api/v1',PUBLIC_SITE_URL:'https://site.example'}));assert.equal(config({APP_ENV:'production',PUBLIC_API_BASE:'https://api.example/api/v1',PUBLIC_SITE_URL:'https://site.example'}).environment,'production');});
test('production URLs match root-hosted static assets and the API route prefix',()=>{
  assert.throws(()=>config({APP_ENV:'production',PUBLIC_API_BASE:'https://api.example/other',PUBLIC_SITE_URL:'https://site.example'}),/api\/v1/);
  assert.throws(()=>config({APP_ENV:'production',PUBLIC_API_BASE:'https://api.example/api/v1',PUBLIC_SITE_URL:'https://site.example/subfolder'}),/root website/);
});
test('API 401 clears session, validation message preserved',async()=>{const original=globalThis.fetch;const storage={value:'token',getItem(){return this.value;},removeItem(){this.value=null;}};const api=new Api('/api/v1',storage);globalThis.fetch=async()=>new Response(JSON.stringify({message:'Sesi berakhir'}),{status:401});try{await assert.rejects(api.get('auth/me'),e=>e instanceof ApiError&&e.status===401);assert.equal(api.token,'');assert.equal(storage.value,null);}finally{globalThis.fetch=original;}});
test('API multipart preserves browser boundary and uses bearer',async()=>{const old=globalThis.fetch;let observed;globalThis.fetch=async(u,o)=>{observed=o;return new Response('{}');};try{const api=new Api('/api/v1',null);api.token='qa';const f=new FormData();f.append('file',new Blob(['RIFF']),'reading.wav');await api.post('siswa/rekaman',f);assert.equal(observed.headers.Authorization,'Bearer qa');assert.equal(observed.headers['Content-Type'],undefined);assert.equal(observed.body,f);}finally{globalThis.fetch=old;}});
test('network failure is recoverable without fabricating response',async()=>{const old=globalThis.fetch;globalThis.fetch=async()=>{throw Error('offline');};try{await assert.rejects(new Api('/api/v1',null).get('health'),e=>e.status===0&&e.message.includes('tidak dapat dihubungi'));}finally{globalThis.fetch=old;}});
test('48kHz hardware capture produces bounded 16kHz upload without touching Sofia',async()=>{const chunks=resample([new Float32Array(48000).fill(.25)],48000,16000);assert.equal(chunks[0].length,16000);assert.equal(chunks[0][123],.25);assert.equal(wavBlob(chunks,16000).size,32044);});
test('recording activity follows captured samples and resets after cancel',()=>{const audio=new LocalAudio(()=>new Player()),mic=new Microphone(audio);assert.equal(microphoneLevel(new Float32Array(4096)),0);assert.ok(microphoneLevel(new Float32Array(4096).fill(.08))>0);assert.equal(microphoneLevel(new Float32Array(4096).fill(1)),1);mic.level=.7;mic.cancel();assert.equal(mic.level,0);});
test('leaving during private download aborts transfer and cannot restart audio',async()=>{let signal;const a=new LocalAudio(()=>new Player());const pending=a.privateRecording({get:(p,o)=>{signal=o.signal;return new Promise((resolve,reject)=>signal.addEventListener('abort',()=>reject(new DOMException('aborted','AbortError'))));}},1);a.stop();await pending;assert.ok(signal.aborted);assert.equal(a.player,null);assert.equal(a.state,'idle');});
test('permission denial reports actual cause and leaves no recording',async()=>{const descriptor=Object.getOwnPropertyDescriptor(globalThis,'navigator');Object.defineProperty(globalThis,'navigator',{value:{mediaDevices:{getUserMedia:()=>Promise.reject(new DOMException('denied','NotAllowedError'))}},configurable:true});try{const m=new Microphone(new LocalAudio(()=>new Player()));await m.start();assert.equal(m.state,'error');assert.match(m.error,/Izin mikrofon ditolak/);assert.equal(m.blob,null);}finally{if(descriptor)Object.defineProperty(globalThis,'navigator',descriptor);else delete globalThis.navigator;}});
test('permission arriving after page exit stops tracks instead of recording',async()=>{let resolve,stopped=0;const descriptor=Object.getOwnPropertyDescriptor(globalThis,'navigator');Object.defineProperty(globalThis,'navigator',{value:{mediaDevices:{getUserMedia:()=>new Promise(r=>resolve=r)}},configurable:true});try{const m=new Microphone(new LocalAudio(()=>new Player()));const p=m.start();m.cancel();resolve({getTracks:()=>[{stop(){stopped++;}}]});await p;assert.equal(stopped,1);assert.equal(m.state,'idle');}finally{if(descriptor)Object.defineProperty(globalThis,'navigator',descriptor);else delete globalThis.navigator;}});
test('rate limit explains actual retry delay',async()=>{const old=globalThis.fetch;globalThis.fetch=async()=>new Response('{"message":"Too Many Attempts."}',{status:429,headers:{'Retry-After':'12'}});try{await assert.rejects(new Api('/api/v1',null).get('health'),e=>e.status===429&&e.message.includes('12 detik'));}finally{globalThis.fetch=old;}});

test('form controls include the submit button associated outside the form', () => {
 const external={type:'submit',textContent:'Simpan tes'};
 const form={elements:[{type:'text'},external],querySelector:()=>null};
 assert.equal(submitButton(form),external);
});
