import test from 'node:test';
import assert from 'node:assert/strict';
import {LocalAudio} from '../src/audio.js';
import {bindNarration,narrationControl,readQuestion,shouldAutoReadQuestion} from '../src/narration.js';

test('autoplay is limited to eligible unanswered question displays',()=>{
  for(const tipe of ['multiple_choice','short_answer','essay','audio_comprehension','word_arrangement','matching','true_false']){
    assert.equal(shouldAutoReadQuestion({tipe,terkirim:false},true,-1,0),true,tipe);
  }
  assert.equal(shouldAutoReadQuestion({tipe:'oral_reading',terkirim:false},true,-1,0),false);
  assert.equal(shouldAutoReadQuestion({tipe:'multiple_choice',terkirim:true},true,-1,0),false);
  assert.equal(shouldAutoReadQuestion({tipe:'multiple_choice',terkirim:false},true,0,0),false);
  assert.equal(shouldAutoReadQuestion({tipe:'multiple_choice',terkirim:false},false,-1,0),false);
  assert.equal(shouldAutoReadQuestion({tipe:'multiple_choice',terkirim:false,penilaian:{allow_audio_instruction:false}},true,-1,0),false);
  assert.equal(shouldAutoReadQuestion({tipe:'multiple_choice',terkirim:false},true,-1,0,true),false);
});

test('automatic reading waits for instruction and cancels on navigation',async()=>{
  const f=fixture(async(_,options)=>options?.blob?new Blob(['mp3']):{data:{status:'ready',version:'v1'}});
  let played=0;
  const read=()=>readQuestion(f.audio,f.a.play.onclick,()=>played++,()=>true,'learning-audio/material/1/content');
  await read();
  assert.equal(played,0);
  f.audio.player.onended();
  assert.equal(played,1);
  f.audio.stop();
  await read();
  const player=f.audio.player;
  f.navigate();
  player.onended();
  assert.equal(played,1);
});

function fixture(get, inline = false) {
  const players=[];
  const audio=new LocalAudio(()=>{const player={playCount:0,pauseCount:0,async play(){this.playCount++;},pause(){this.pauseCount++;},removeAttribute(){},load(){}};players.push(player);return player;});
  const box=()=>({isConnected:true,play:{setAttribute(){},classList:{toggle(){}}},replay:inline?null:{},status:{},disclosure:{hidden:true},querySelector(s){return s.includes('ai-disclosure')?this.disclosure:s.endsWith('play]')&&!s.endsWith('replay]')?this.play:s.endsWith('replay]')?this.replay:this.status;}});
  const a=box(), b=box();let epoch=1;
  const ctx={audio,api:{get},epoch:()=>epoch,isCurrent:n=>n===epoch};
  bindNarration({querySelector:s=>s.includes('"a"')?a:b},ctx,{a:'learning-audio/material/1/content',b:'learning-audio/question/2/instruction?attempt=3'});
  return {a,b,audio,players,ctx,navigate(){epoch++;audio.stop();}};
}

test('narration does not interrupt microphone recording',async()=>{
  const f=fixture(async()=>{throw Error('No request expected');});
  f.ctx.mic={state:'recording'};
  await f.a.play.onclick();
  assert.match(f.a.status.textContent,/Hentikan perekaman/);
  assert.equal(f.players.length,0);f.navigate();
});

test('stored narration playback pause resume replay',async()=>{
  let metadata=0,downloads=0;
  const f=fixture(async(path,options)=>{if(options?.blob){downloads++;assert.match(path,/file=1&version=v1/);return new Blob(['mp3']);}metadata++;return {data:{status:'ready',version:'v1'}};});
  await f.a.play.onclick();assert.equal(f.audio.state,'playing');assert.equal(downloads,1);
  await f.a.play.onclick();assert.equal(f.audio.state,'paused');
  await f.a.play.onclick();assert.equal(f.audio.state,'playing');assert.equal(downloads,1);
  await f.a.replay.onclick();assert.equal(downloads,2);assert.equal(metadata,2);
  f.navigate();assert.equal(f.audio.player,null);
});

test('Supertonic playback presents the AI disclosure only for ready audio',async()=>{
  const f=fixture(async(_,options)=>options?.blob?new Blob(['mp3']):{data:{status:'ready',version:'v1',provider:'supertonic-3'}});
  await f.a.play.onclick();
  assert.equal(f.a.disclosure.hidden,false);
  assert.match(narrationControl('ai-audio'),/Audio dihasilkan menggunakan teknologi AI\./);
  f.navigate();
  const pending=fixture(async()=>({data:{status:'pending',provider:'supertonic-3'}}));
  await pending.a.play.onclick();
  assert.equal(pending.a.disclosure.hidden,true);
  pending.navigate();
});

test('pending unavailable error never request audio bytes',async()=>{
  for(const status of ['pending','unavailable','error']){
    const f=fixture(async(_,options)=>{assert.equal(options,undefined);return {data:{status}};});
    await f.a.play.onclick();assert.equal(f.players.length,0);assert.ok(f.a.status.textContent.length);assert.equal(f.a.play.disabled,false);f.navigate();
  }
});

test('inline speaker plays when pending audio becomes ready without a second click',async()=>{
  let requests=0;
  const f=fixture(async(_,options)=>options?.blob?new Blob(['mp3']):
    {data:++requests===1?{status:'pending'}:{status:'ready',version:'v1'}},true);
  await f.a.play.onclick();
  assert.equal(requests,2);
  assert.equal(f.audio.state,'playing');
  assert.match(narrationControl('instruction','Dengarkan instruksi',true),/aria-label="Dengarkan instruksi"/);
  f.navigate();
});

test('rapid clicks and route change invalidate pending download',async()=>{
  let resolve,calls=0;
  const f=fixture(()=>{calls++;return new Promise(r=>{resolve=r;});});
  const pending=f.a.play.onclick();await f.a.play.onclick();assert.equal(calls,1);
  f.navigate();resolve({data:{status:'ready',version:'v1'}});await pending;assert.equal(f.players.length,0);
});

test('another audio selection wins over slower request',async()=>{
  let resolve;
  const f=fixture(async(path,options)=>{
    if(path.includes('/material/'))return new Promise(r=>{resolve=r;});
    if(options?.blob)return new Blob(['mp3']);
    return {data:{status:'ready',version:'v1'}};
  });
  const first=f.a.play.onclick();await f.b.play.onclick();resolve({data:{status:'ready',version:'v1'}});await first;
  assert.equal(f.players.length,1);assert.match(f.audio.key,/question/);f.navigate();
});

test('transport failure permits user retry and controls are labelled',async()=>{
  let fail=true;
  const f=fixture(async(_,options)=>{if(fail)throw Error('offline');return options?.blob?new Blob(['mp3']):{data:{status:'ready',version:'v1'}};});
  await f.a.play.onclick();assert.equal(f.a.status.textContent,'offline');assert.equal(f.a.play.disabled,false);
  fail=false;await f.a.play.onclick();assert.equal(f.audio.state,'playing');f.navigate();
  assert.match(narrationControl('x','Dengarkan materi'),/Dengarkan materi/);assert.match(narrationControl('x'),/aria-live="polite"/);
});
