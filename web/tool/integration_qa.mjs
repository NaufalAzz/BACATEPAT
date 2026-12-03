import {mkdir,writeFile,readFile} from 'node:fs/promises';
import {createHash,randomBytes} from 'node:crypto';
import path from 'node:path';
import {spawnSync} from 'node:child_process';
import {root} from './build.mjs';
const base='http://127.0.0.1:5174/api/v1';
const out=path.join(root,'review');await mkdir(out,{recursive:true});
const results=[];
function check(name,ok,detail=''){results.push({name,status:ok?'PASS':'FAIL',detail});if(!ok)console.error('FAIL',name,detail);}
async function req(p,token='',data,method=data?'POST':'GET',expected=200){
  let r;for(let retry=0;retry<3;retry++){
    r=await fetch(`${base}/${p}`,{method,headers:{Accept:'application/json',...(token?{Authorization:`Bearer ${token}`} :{}),...(data?{'Content-Type':'application/json'}:{})},body:data?JSON.stringify(data):undefined});
    if(r.status!==429)break;await new Promise(resolve=>setTimeout(resolve,Math.min(60000,(Number(r.headers.get('Retry-After'))||5)*1000)));
  }
  const body=await r.json();if(r.status!==expected)throw Error(`${method} ${p}: ${r.status} ${JSON.stringify(body)}`);return body;
}
// Explicit connection arguments guard the QA instance; no application environment is changed.
const mysql='C:/laragon/bin/mysql/mysql-8.4.3-winx64/bin/mysql.exe';
const guard=spawnSync(mysql,['--host=127.0.0.1','--port=3308','--user=root','--batch','--skip-column-names','bacatepat_qa_20261203','-e','SELECT DATABASE();'],{encoding:'utf8'});
if(guard.error||guard.status!==0||guard.stdout?.trim()!=='bacatepat_qa_20261203')throw Error(`QA database guard failed. No mutation attempted. ${guard.error?.code||guard.stderr||''}`);
const health=await fetch(`${base}/health`);
if(health.headers.get('X-Bacatepat-QA')!=='bacatepat_qa_20261203:3308')throw Error('API target is not the guarded QA worker. No mutation attempted.');
check('QA database is explicitly isolated on port 3308',true);
const login=async(username,password,role)=>req('auth/login','',{username,password,role,device_name:'Website QA'});
const t=(await login('demo.guru.rina','BacaTepatDemo26!','guru')).data;
await req('auth/me',t.token);check('Teacher login and bearer session',true);
await req('auth/login','',{username:'demo.guru.rina',password:'incorrect-password',role:'guru',device_name:'Website QA negative'},'POST',401);check('Wrong password rejected',true);
await req('siswa/beranda',t.token,undefined,'GET',403);check('Teacher cannot use student role endpoints',true);
await req('guru/kelas',t.token,{nama_kelas:'',tingkat:9,tahun_ajaran:'wrong'},'POST',422);check('Class validation runs server side',true);
const suffix=randomBytes(3).toString('hex'),password='WebsiteQA-2026!';
const c=(await req('guru/kelas',t.token,{nama_kelas:`Web QA ${suffix}`,tingkat:1,tahun_ajaran:'2026/2027'},'POST',201)).data;
await req(`guru/kelas/${c.id}`,t.token,{nama_kelas:`Web QA ${suffix} edit`,tingkat:1,tahun_ajaran:'2026/2027'},'PUT');
check('Class create/update persists through fresh GET',(await req('guru/kelas',t.token)).data.some(x=>x.id===c.id&&x.nama_kelas.endsWith('edit')));
const student=(await req('guru/siswa',t.token,{nama:`Siswa Website QA ${suffix}`,username:`qa.web.${suffix}`,password,kelas_id:c.id,nama_wali:'Wali QA',persetujuan_wali:true,persetujuan_ai:false},'POST',201)).data;
const s=(await login(`qa.web.${suffix}`,password,'siswa')).data;
await req('guru/dashboard',s.token,undefined,'GET',403);check('Student cannot access teacher administration',true);
const mat=(await req('guru/materi',t.token,{judul:`QA Buku ${suffix}`,aspek:'kata',tingkat_kesulitan:1,konten:'Buku',status:'aktif'},'POST',201)).data;
const oral=(await req('guru/soal',t.token,{materi_id:mat.id,aspek:'kata',tingkat_kesulitan:1,tipe:'baca_lisan',penggunaan:'latihan',pertanyaan:'Baca kata berikut dengan jelas.',teks_target:'Buku'},'POST',201)).data;
await req(`guru/soal/${oral.id}/review`,t.token,{status_review:'disetujui'},'PATCH');
const ids=[];
for(const aspek of ['huruf','suku_kata','kata','kalimat']){
 const q=(await req('guru/soal',t.token,{aspek,tingkat_kesulitan:1,tipe:'pilihan_ganda',penggunaan:'diagnostik',pertanyaan:'Mana kata yang sesuai?',stimulus:'Buku',opsi_jawaban:['bola','buku','baju','batu'],kunci_jawaban:'buku'},'POST',201)).data;
 await req(`guru/soal/${q.id}/review`,t.token,{status_review:'disetujui'},'PATCH');ids.push(q.id);
}
const diagnostic=(await req('guru/diagnostik',t.token,{judul:`Tes Website QA ${suffix}`,kelas_id:c.id,soal:ids.map((id,i)=>({soal_id:id,urutan:i+1}))},'POST',201)).data;
await req(`guru/diagnostik/${diagnostic.id}/status`,t.token,{status:'aktif'},'PATCH');
check('Diagnostic with four approved aspects created and activated',true);
const a=(await req('siswa/diagnostik/mulai',s.token,{tes_id:diagnostic.id},'POST',201)).data;
check('Student receives actual immutable question snapshot',a.soal.length===4&&a.soal.every(q=>!('kunci_jawaban'in q)));
await req(`siswa/diagnostik/hasil/${a.hasil_id}/jawaban`,s.token,{soal_id:ids[0],jawaban:'not-a-valid-option'},'POST',422);check('Invalid answer rejected by server',true);
// Leave the actual diagnostic in progress for browser exercise and submission tests.
const fixture={username:`qa.web.${suffix}`,password,student:student.siswa_id,class:c.id,material:mat.id,oral:oral.id,diagnostic:diagnostic.id,diagnosticAttempt:a.hasil_id,questions:ids};
await writeFile(path.join(out,'fixture.json'),JSON.stringify(fixture,null,2));
const learning=(await req('auth/learning-data',s.token)).data;
check('Teacher material/diagnostic writes visible to student shared contract',learning.materials.some(x=>x.id===mat.id)&&learning.tests.some(x=>x.id===diagnostic.id));
const loginAgain=(await login(`qa.web.${suffix}`,password,'siswa')).data;
check('Data persists after new login',(await req('auth/learning-data',loginAgain.token)).data.materials.some(x=>x.id===mat.id));
const baseline=JSON.parse(await readFile(path.join(root,'../mobile/review/release-hardening/audio-sha256.json'),'utf8'));
const hashRows=[];
for(const kind of ['letters','words'])for(const letter of 'abcdefghijklmnopqrstuvwxyz'){
  const p=`assets/audio/alphabet/${kind}/${letter}.mp3`,source=await readFile(path.join(root,'../mobile',p));
  const r=await fetch(`http://127.0.0.1:5174/${p}`),copy=Buffer.from(await r.arrayBuffer());const sha=createHash('sha256').update(source).digest('hex');
  hashRows.push({path:p,sha256:sha,websiteMatches:r.ok&&source.equals(copy),baselineMatches:baseline.files[p]===sha});
}
check('52 MP3 source and served website bytes identical',hashRows.every(x=>x.websiteMatches));
check('52 source MP3s identical to mobile hardening baseline',hashRows.every(x=>x.baselineMatches));
await writeFile(path.join(out,'audio-sha256.json'),JSON.stringify({baselineType:typeof baseline,files:hashRows},null,2));
const ffprobe=path.join(root,'../mobile/.dart_tool/final-qa-ffmpeg/ffprobe.exe');let valid=0;
for(const x of hashRows){const r=spawnSync(ffprobe,['-v','error','-show_entries','format=duration:stream=codec_name,sample_rate,channels','-of','json',path.join(root,'../mobile',x.path)],{encoding:'utf8'});if(r.status===0){const j=JSON.parse(r.stdout);if(j.streams?.[0]?.codec_name==='mp3'&&Number(j.format.duration)>0)valid++;}}
check('FFprobe validates all 52 actual MP3 files',valid===52,`${valid}/52`);
await req('auth/logout',loginAgain.token,{});await req('auth/me',loginAgain.token,undefined,'GET',401);check('Logout revokes bearer token',true);
await writeFile(path.join(out,'integration-results.json'),JSON.stringify({database:'bacatepat_qa_20261203:3308',checks:results},null,2));
console.log(JSON.stringify({PASS:results.filter(x=>x.status==='PASS').length,FAIL:results.filter(x=>x.status==='FAIL').length,fixture}));
