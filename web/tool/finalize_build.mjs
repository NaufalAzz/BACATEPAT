import {readFile,writeFile,mkdir} from 'node:fs/promises';
import {spawnSync} from 'node:child_process';
import {createHash} from 'node:crypto';
import path from 'node:path';
import {root} from './build.mjs';
const out=path.join(root,'review');await mkdir(out,{recursive:true});
const checks=[];
function run(script,env,log){const p=spawnSync(process.execPath,[path.join(root,'tool',script)],{cwd:root,env:{...process.env,...env},encoding:'utf8'});return writeFile(path.join(out,log),`${p.stdout||''}${p.stderr||''}`).then(()=>p.status);}
checks.push({name:'Syntax and source guards',status:await run('check.mjs',{},'lint.log')===0?'PASS':'FAIL'});
checks.push({name:'Static QA build with fingerprinted module tree',status:await run('build.mjs',{APP_ENV:'qa',PUBLIC_API_BASE:'/api/v1'},'build.log')===0?'PASS':'FAIL'});
checks.push({name:'Production build rejects missing real deployment URLs',status:await run('build.mjs',{APP_ENV:'production',PUBLIC_API_BASE:'',PUBLIC_SITE_URL:''},'production-guard.log')!==0?'PASS':'FAIL'});
const baseline=JSON.parse(await readFile(path.join(root,'../mobile/review/release-hardening/audio-sha256.json'),'utf8')).files,files=[];
for(const kind of ['letters','words'])for(const c of 'abcdefghijklmnopqrstuvwxyz'){
 const p=`assets/audio/alphabet/${kind}/${c}.mp3`,s=await readFile(path.join(root,'../mobile',p)),d=await readFile(path.join(root,'dist',p));const sha=createHash('sha256').update(s).digest('hex');files.push({path:p,sha256:sha,baselineMatches:baseline[p]===sha,bundleMatches:s.equals(d)});
}
checks.push({name:'All 52 Sofia source files unchanged against hardening baseline',status:files.every(x=>x.baselineMatches)?'PASS':'FAIL'});
checks.push({name:'All 52 production bundle MP3s byte-identical to source',status:files.every(x=>x.bundleMatches)?'PASS':'FAIL'});
checks.push({name:'Arimo bundle font identical to frozen mobile asset',status:(await readFile(path.join(root,'../mobile/assets/fonts/Arimo-Variable.ttf'))).equals(await readFile(path.join(root,'dist/assets/fonts/Arimo-Variable.ttf')))?'PASS':'FAIL'});
await writeFile(path.join(out,'protection-results.json'),JSON.stringify({checks,files,release:'HOLD'},null,2));
console.log(JSON.stringify({PASS:checks.filter(x=>x.status==='PASS').length,FAIL:checks.filter(x=>x.status==='FAIL').length}));
if(checks.some(x=>x.status==='FAIL'))process.exitCode=1;
