import test from 'node:test';
import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import {studentPage} from '../src/student.js';

const css=readFileSync(new URL('../src/theme-tokens.css',import.meta.url),'utf8');
const light=css.match(/:root\{--theme-text:[^}]+\}/)?.[0]||'';
const dark=css.match(/:root\[data-theme="dark"\]\{--theme-text:[^}]+\}/)?.[0]||'';
const color=(block,name)=>{
  const value=block.match(new RegExp(`--${name}:(#[0-9a-f]{6})`,'i'))?.[1];
  assert.ok(value,`${name} must be defined`);
  return value;
};
const luminance=hex=>{
  const channels=hex.match(/[0-9a-f]{2}/gi).slice(0,3).map(channel=>parseInt(channel,16)/255);
  const [r,g,b]=channels.map(value=>value<=.04045?value/12.92:((value+.055)/1.055)**2.4);
  return .2126*r+.7152*g+.0722*b;
};
const contrast=(a,b)=>{
  const [higher,lower]=[luminance(a),luminance(b)].sort((x,y)=>y-x);
  return (higher+.05)/(lower+.05);
};

test('golden text and filled accents retain readable contrast in both themes',()=>{
  for(const theme of [light,dark]){
    assert.ok(contrast(color(theme,'gold-ink'),color(theme,'gold-surface'))>=4.5);
    assert.ok(contrast(color(theme,'gold-on-fill'),color(theme,'gold'))>=4.5);
  }
  assert.ok(contrast(color(light,'gold-soft'),'#176f63')>=4.5,'student hero eyebrow must remain readable');
  assert.ok(contrast(color(light,'gold-soft'),'#315f8f')>=4.5,'teacher dashboard eyebrow must remain readable');
  assert.ok(contrast(color(dark,'gold-soft'),'#21463f')>=4.5,'dark student hero eyebrow must remain readable');
  assert.ok(contrast(color(dark,'gold-soft'),'#243f59')>=4.5,'dark teacher dashboard eyebrow must remain readable');
});

test('only actual recommendations receive the golden dashboard treatment',async()=>{
  const materials=[
    {id:1,title:'Materi Huruf',aspect_code:'huruf',level:1},
    {id:2,title:'Materi Kata',aspect_code:'kata',level:1},
  ];
  const data={materials,recommendations:[{material_id:2}],practice:[],questions:[]};
  let html='';
  const ctx={route:'/siswa/beranda',data,user:{nama:'Anak Belajar',kelas:'1A'},epoch:()=>1,isCurrent:()=>true,api:{get:async path=>({data:path.includes('adaptif')?null:[]})}};
  await studentPage(ctx,value=>{html=value;});
  assert.equal((html.match(/class="list-item aspect-visual is-recommended"/g)||[]).length,1);
  assert.match(html,/is-recommended[^>]*href="#\/siswa\/materi\/2\?latihan=1"/);
  data.recommendations=[];
  await studentPage(ctx,value=>{html=value;});
  assert.doesNotMatch(html,/is-recommended|Disarankan untukmu/);
});
