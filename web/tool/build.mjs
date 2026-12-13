import {cp, mkdir, readFile, writeFile, readdir, stat, rm} from 'node:fs/promises';
import {createHash} from 'node:crypto';
import {fileURLToPath} from 'node:url';
import path from 'node:path';
import {existsSync} from 'node:fs';
export const root = path.resolve(fileURLToPath(new URL('../', import.meta.url)));
if(existsSync(path.join(root,'.env')))process.loadEnvFile(path.join(root,'.env'));
export async function assets(target = path.join(root, 'public')) {
  const mobile = path.join(root, '../mobile/assets');
  await mkdir(target, {recursive:true});
  for (const dir of ['fonts','images/reference']) await cp(path.join(mobile,dir),path.join(target,'assets',dir),{recursive:true});
  for(const kind of ['letters','words'])await mkdir(path.join(target,'assets/audio/alphabet',kind),{recursive:true});
  for(const file of ['catalog.json','DISTRIBUTION.md','NOTICE.txt','LICENSE-Libra-TTS.txt']) {
    try{await cp(path.join(mobile,'audio/alphabet',file),path.join(target,'assets/audio/alphabet',file));}catch(e){if(e.code!=='ENOENT')throw e;}
  }
  const hashes = {};
  for(const kind of ['letters','words']) for(const c of 'abcdefghijklmnopqrstuvwxyz') {
    const p=`audio/alphabet/${kind}/${c}.mp3`;
    hashes[p]=createHash('sha256').update(await readFile(path.join(mobile,p))).digest('hex');
    await cp(path.join(mobile,p),path.join(target,'assets',p));
  }
  await writeFile(path.join(target,'assets/audio-fingerprints.json'),JSON.stringify(hashes,null,2));
  return hashes;
}
export function config(env=process.env) {
  const base=env.PUBLIC_API_BASE || '/api/v1';
  if(env.APP_ENV==='production') {
    for(const [key,value] of [['PUBLIC_SITE_URL',env.PUBLIC_SITE_URL],['PUBLIC_API_BASE',base]]) {
      let u;try{u=new URL(value);}catch{throw Error(`${key} wajib berupa URL HTTPS production.`);}
      if(u.protocol!=='https:'||/^(localhost|127\.|0\.|\[::1\])/.test(u.hostname)||u.username||u.password||u.search||u.hash) throw Error(`${key} production tidak valid.`);
      if(key==='PUBLIC_SITE_URL'&&u.pathname!=='/')throw Error('PUBLIC_SITE_URL harus menunjuk root website; aset menggunakan path absolut.');
      if(key==='PUBLIC_API_BASE'&&u.pathname.replace(/\/$/,'')!=='/api/v1')throw Error('PUBLIC_API_BASE harus berakhir tepat pada /api/v1.');
    }
  }
  return {apiBase:base, environment:env.APP_ENV||'development'};
}
if(process.argv[1]===fileURLToPath(import.meta.url)) {
  const cfg=config(); const dist=path.join(root,'dist');
  await mkdir(dist,{recursive:true});
  const sourceFiles=(await readdir(path.join(root,'src'))).sort();
  const sourceHash=createHash('sha256');
  for(const f of sourceFiles){const sourcePath=path.join(root,'src',f);if((await stat(sourcePath)).isDirectory()){for(const nested of (await readdir(sourcePath)).sort())sourceHash.update(await readFile(path.join(sourcePath,nested)));continue;}sourceHash.update(await readFile(sourcePath));}
  const codeVersion=sourceHash.digest('hex').slice(0,16),bundle=`src-${codeVersion}`;
  await cp(path.join(root,'src'),path.join(dist,bundle),{recursive:true});
  await writeFile(path.join(dist,'index.html'),(await readFile(path.join(root,'index.html'),'utf8')).replaceAll('/src/',`/${bundle}/`));
  const hashes=await assets(dist);
  await writeFile(path.join(dist,'config.json'),JSON.stringify(cfg));
  await writeFile(path.join(dist,'asset-version.json'),JSON.stringify({codeVersion,version:createHash('sha256').update(JSON.stringify(hashes)).digest('hex')}));
  const oldBundles=(await readdir(dist,{withFileTypes:true}))
    .filter(entry=>entry.isDirectory()&&/^src-[a-f0-9]{16}$/.test(entry.name)&&entry.name!==bundle);
  const previous=await Promise.all(oldBundles.map(async entry=>({name:entry.name,modified:(await stat(path.join(dist,entry.name))).mtimeMs})));
  previous.sort((a,b)=>b.modified-a.modified);
  for(const entry of previous.slice(1)){
    const oldBundle=path.resolve(dist,entry.name);
    if(!oldBundle.startsWith(dist+path.sep))throw Error('Invalid build bundle path.');
    await rm(oldBundle,{recursive:true,force:true});
  }
  console.log(`Build selesai: dist; ${Object.keys(hashes).length} MP3 identik. Public release HOLD.`);
}
