import assert from 'node:assert/strict';
import {readFile} from 'node:fs/promises';
import {bindDemoRecordButton,demoOralSimulationModel,demoRecordButtonLabel} from '../src/oral-reading.js';
import {demoOralSimulationMarkup} from '../src/student.js';

const data={materials:[{id:31,title:'Bacaan',status:'active'}],questions:[
  {id:1,material_id:31,question_type:'oral_reading',review_status:'approved',usage_scope:'practice',target_text:'Budi baca buku.'},
  {id:2,material_id:31,question_type:'oral_reading',review_status:'draft',usage_scope:'practice',target_text:'Draft.'},
  {id:3,material_id:31,question_type:'oral_reading',review_status:'approved',usage_scope:'diagnostic',target_text:'Diagnostik.'},
  {id:4,material_id:31,question_type:'oral_reading',review_status:'approved',usage_scope:'practice',target_text:'   '},
  {id:5,material_id:99,question_type:'oral_reading',review_status:'approved',usage_scope:'practice',target_text:'Materi lain.'},
]};
const before=JSON.stringify(data);
const model=demoOralSimulationModel(data,31);
assert.equal(model.material.title,'Bacaan');
assert.deepEqual(model.questions.map(question=>question.id),[1]);
assert.equal(JSON.stringify(data),before,'demo simulation model must not mutate account data');
assert.deepEqual(demoOralSimulationModel(data,99).questions,[]);
console.log('PASS demo oral simulation selects only approved, accessible-use reading targets');

const studentSource=await readFile(new URL('../src/student.js',import.meta.url),'utf8');
const demoRoute=studentSource.slice(studentSource.indexOf('function demoOralSimulationPage'),studentSource.indexOf('export async function exercisePage'));
for(const required of ['ctx.mic.start()','ctx.mic.stop()','ctx.mic.replay()','ctx.mic.cancel()','Persetujuan orang tua atau wali','Setujui dan lanjutkan','soundEffects.event(\'exercise\')']) assert.ok(demoRoute.includes(required),`missing demo recorder behavior: ${required}`);
assert.ok(!demoRoute.includes('ctx.api.'),'demo microphone flow must not call the API');
console.log('PASS demo recorder route uses local microphone controls, guardian consent, cleanup and no API submission');

const markup=demoOralSimulationMarkup({title:'Membaca di Rumah',target:'Budi membaca buku.',index:1,count:2});
assert.equal((markup.match(/Mode Demo/g)||[]).length,1,'privacy notice should be the only demo label');
for(const component of ['exercise-progress','voice-target-card','voice-recorder-panel','data-demo-record-toggle','data-demo-play','data-demo-finish','data-demo-playback-progress'])assert.ok(markup.includes(component),`missing shared recording design/control: ${component}`);
assert.doesNotMatch(markup,/data-demo-again|data-demo-record-toggle[^>]*hidden|voice-record-rings[^>]*aria-hidden/, 'one accessible microphone control must remain visible throughout recording');
assert.match(markup,/Selesaikan Latihan/);
assert.match(markup,/tidak dikirim ke server/);
assert.match(markup,/aria-valuenow="2"/);
assert.doesNotMatch(markup,/<span class="badge">Mode Demo/);
for(const [state,label] of Object.entries({idle:'Mulai Rekaman',loading:'Menyiapkan mikrofon',recording:'Hentikan Rekaman',ready:'Rekam Ulang',error:'Coba Rekam Lagi'}))assert.equal(demoRecordButtonLabel(state),label);
const calls=[];let state='idle';const button={onclick:null,click(){this.onclick?.();}};
bindDemoRecordButton(button,{state:()=>state,start:()=>calls.push('start'),stop:()=>calls.push('stop'),rerecord:()=>calls.push('rerecord')});
button.click();state='recording';button.click();state='ready';button.click();state='error';button.click();
assert.deepEqual(calls,['start','stop','rerecord','start'],'bound user clicks must invoke the matching recording action');
console.log('PASS demo recording button invokes start/stop/re-record for actual state and remains accessible after stop');
