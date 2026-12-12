import test from 'node:test';
import assert from 'node:assert/strict';
import {questionPreviewHTML} from '../src/question-preview.js';

const types=['multiple_choice','short_answer','essay','oral_reading','audio_comprehension','word_arrangement','matching','true_false'];
for(const type of types)test(`teacher preview renders ${type} without student submission controls`,()=>{
  const html=questionPreviewHTML({question_type:type,prompt:'Baca kata buku.',stimulus_text:'Petunjuk bacaan',target_text:'Buku',options:[{option_text:'Buku'},{option_text:'Bola'}],assessment:{jawaban:['Buku dibaca jelas'],pasangan:[{kiri:'bu',kanan:'ku'}]}});
  assert.match(html,/data-question-preview/);
  assert.match(html,/Baca kata buku/);
  assert.match(html,/data-preview-reset/);
  assert.match(html,/data-preview-expand/);
  assert.doesNotMatch(html,/data-action="answer"|data-upload|hasil_latihan_id|hasil_diagnostik_id/);
  if(type==='oral_reading')assert.match(html,/data-preview-record/);
  if(type==='matching')assert.match(html,/data-match/);
  if(type==='word_arrangement')assert.match(html,/data-word-bank/);
});
