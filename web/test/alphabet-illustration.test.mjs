import test from 'node:test';
import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import {alphabetIllustration,alphabetIllustrationWords,alphabetVisualState} from '../src/alphabet-illustration.js';
import {LocalAudio} from '../src/audio.js';

const catalog=JSON.parse(readFileSync(new URL('../../mobile/assets/audio/alphabet/catalog.json',import.meta.url),'utf8'));

test('all 26 example visuals match the actual Sofia word mapping',()=>{
  assert.equal(Object.keys(alphabetIllustrationWords).length,26);
  for(const letter of 'abcdefghijklmnopqrstuvwxyz'){
    const word=alphabetIllustrationWords[letter];
    assert.equal(word,catalog.clips[`${letter}-word`].text,letter);
    const visual=alphabetIllustration(letter,word);
    assert.match(visual,letter==='a'?/apple\.png/:/viewBox="0 0 100 100"/,letter);
    assert.doesNotMatch(visual,/class="word-art"/,letter);
    assert.doesNotMatch(visual,/<script|onload=|onclick=/i,letter);
  }
});

test('only the selected clip activates the associated illustration',()=>{
  const audio={state:'playing',key:'letters:b'};
  assert.deepEqual(alphabetVisualState(audio,'b'),{letter:true,word:false});
  audio.key='words:b';
  assert.deepEqual(alphabetVisualState(audio,'b'),{letter:false,word:true});
  assert.deepEqual(alphabetVisualState(audio,'c'),{letter:false,word:false});
  for(const state of ['loading','paused','replay','error','idle']){
    audio.state=state;
    assert.deepEqual(alphabetVisualState(audio,'b'),{letter:false,word:false},state);
  }
});

test('real audio lifecycle clears the visual after completion, failure and rapid switching',async()=>{
  const players=[];
  const audio=new LocalAudio(()=>{
    const player={paused:true,play(){this.paused=false;return Promise.resolve();},pause(){this.paused=true;},removeAttribute(){},load(){}};
    players.push(player);return player;
  });
  await audio.play('/a.mp3','words:a');
  assert.equal(alphabetVisualState(audio,'a').word,true);
  await audio.play('/b.mp3','letters:b');
  assert.deepEqual(alphabetVisualState(audio,'a'),{letter:false,word:false});
  assert.equal(alphabetVisualState(audio,'b').letter,true);
  assert.equal(players[0].paused,true);
  players[1].onended();
  assert.equal(alphabetVisualState(audio,'b').letter,false);
  await audio.play('/c.mp3','words:c');
  players[2].onerror();
  assert.equal(alphabetVisualState(audio,'c').word,false);
  audio.stop();
  assert.equal(alphabetVisualState(audio,'c').word,false);
});

test('existing reduced-motion rules disable illustration movement but retain playback state',()=>{
  const styles=readFileSync(new URL('../src/styles.css',import.meta.url),'utf8');
  const motion=readFileSync(new URL('../src/motion.css',import.meta.url),'utf8');
  assert.match(styles,/\.reduced-motion \*\{animation:none!important;transition:none!important\}/);
  assert.match(motion,/\.letter-panel\.word-playing/);
  assert.match(motion,/\.example \[data-play=words\]\.is-playing/);
  assert.deepEqual(alphabetVisualState({state:'playing',key:'words:a'},'a'),{letter:false,word:true});
});
