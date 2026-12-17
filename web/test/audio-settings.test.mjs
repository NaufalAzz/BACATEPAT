import test from 'node:test';
import assert from 'node:assert/strict';
import {AudioPreferences,audioPreferences,audioSpeeds} from '../src/audio-preferences.js';
import {LocalAudio} from '../src/audio.js';
import {audioSettingsButton} from '../src/audio-settings.js';

test('volume, mute, five speeds, persistence and reset',()=>{
  let stored;const storage={getItem:()=>stored,setItem:(_,v)=>stored=v};
  const p=new AudioPreferences(storage);
  assert.deepEqual(audioSpeeds,[.5,.75,1,1.25,1.5]);
  p.apply({volume:.42,speed:.75});p.toggleMute();assert.equal(p.effectiveVolume,0);
  const loaded=new AudioPreferences(storage);assert.equal(loaded.speed,.75);assert.equal(loaded.effectiveVolume,0);
  loaded.apply({autoReadQuestions:false});assert.equal(new AudioPreferences(storage).autoReadQuestions,false);
  loaded.toggleMute();assert.equal(loaded.effectiveVolume,.42);
  loaded.apply({volume:0});loaded.toggleMute();assert.equal(loaded.effectiveVolume,1);
  loaded.reset();assert.equal(new AudioPreferences(storage).speed,1);assert.equal(new AudioPreferences(storage).autoReadQuestions,true);
});
test('invalid persistence, values and unavailable storage are safe',()=>{
  const p=new AudioPreferences({getItem:()=>'{broken',setItem:()=>{throw Error('blocked');}});
  p.apply({volume:Infinity,speed:10});assert.equal(p.volume,1);assert.equal(p.speed,1);assert.ok(p.error);
  p.apply({volume:-1});assert.equal(p.effectiveVolume,0);
});
test('learning playback updates live without restart; recordings retain original settings',async()=>{
  let count=0;const player={defaultPlaybackRate:1,set src(_){this.playbackRate=1;},async play(){this.playbackRate=this.defaultPlaybackRate;count++;},pause(){},removeAttribute(){},load(){}};
  const a=new LocalAudio(()=>player);
  audioPreferences.apply({volume:.35,speed:.75});await a.play('a.mp3','letter:a');
  assert.equal(player.volume,.35);assert.equal(player.playbackRate,.75);assert.equal(player.defaultPlaybackRate,.75);
  audioPreferences.apply({volume:.8,speed:1.25});assert.equal(player.volume,.8);assert.equal(player.playbackRate,1.25);assert.equal(count,1);
  audioPreferences.toggleMute();assert.equal(player.volume,0);
  for(const key of ['microphone','recording:12']){
    await a.play('blob:recording',key);assert.equal(player.volume,1);assert.equal(player.playbackRate,1);
    audioPreferences.apply({speed:.5,volume:.2});assert.equal(player.volume,1);assert.equal(player.playbackRate,1);
  }
  a.stop();audioPreferences.reset();assert.equal(a.player,null);
});

test('shared audio trigger includes a visible Audio label and speaker icon',()=>{
  const html=audioSettingsButton();assert.match(html,/<span>Audio<\/span>/);assert.match(html,/<svg/);assert.match(html,/aria-haspopup="dialog"/);
});
