import {cp, mkdir, readFile, writeFile, readdir, stat, rm} from 'node:fs/promises';
import {createHash} from 'node:crypto';
import {fileURLToPath} from 'node:url';
import path from 'node:path';
import {existsSync} from 'node:fs';
import {validateDist} from './validate-dist.mjs';
import {qrSvg} from './qr-svg.mjs';
export const root = path.resolve(fileURLToPath(new URL('../', import.meta.url)));
if(existsSync(path.join(root,'.env')))process.loadEnvFile(path.join(root,'.env'));
export async function assets(target = path.join(root, 'public')) {
  const mobile = path.join(root, '../mobile/assets');
  await mkdir(target, {recursive:true});
  for (const dir of ['fonts','images/reference']) await cp(path.join(mobile,dir),path.join(target,'assets',dir),{recursive:true});
  await cp(path.join(root,'assets'),path.join(target,'assets'),{recursive:true});
  await writeFile(path.join(target,'assets/android-download-qr.svg'),qrSvg('https://bacatepat.web.id/unduh/android'));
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
  const releaseVersion=env.ANDROID_RELEASE_VERSION?.trim()||'';
  const releaseNotes=(env.ANDROID_RELEASE_NOTES||'').trim().slice(0,1000);
  const releaseDefinitions=[['ANDROID_RELEASE_ARM64','arm64-v8a'],['ANDROID_RELEASE_ARMV7','armeabi-v7a']];
  const releaseEntries=releaseDefinitions.flatMap(([prefix,abi])=>{
    const releaseUrl=env[`${prefix}_URL`]?.trim()||'';
    if(!releaseUrl)return [];
    let url;try{url=new URL(releaseUrl);}catch{throw Error(`${prefix}_URL wajib URL GitHub Releases HTTPS yang valid.`);}
    const filename=env[`${prefix}_FILENAME`]?.trim()||'';
    const size=Number(env[`${prefix}_SIZE_BYTES`]);
    const sha256=env[`${prefix}_SHA256`]?.trim()||'';
    const parts=url.pathname.split('/').filter(Boolean);
    if(url.protocol!=='https:'||url.hostname!=='github.com'||url.username||url.password||url.search||url.hash||parts.length!==6||parts[2]!=='releases'||parts[3]!=='download'||!parts[4]||!/^[a-zA-Z0-9][a-zA-Z0-9._-]*\.apk$/.test(filename)||decodeURIComponent(parts[5])!==filename||!/^\d+\.\d+\.\d+(?:[+-][a-zA-Z0-9._-]+)?$/.test(releaseVersion)||!Number.isSafeInteger(size)||size<=0||!/^[a-fA-F0-9]{64}$/.test(sha256))throw Error(`Metadata ${prefix} belum lengkap atau tidak cocok dengan URL aset GitHub.`);
    return [{url:url.href,filename,version:releaseVersion,abi,sizeBytes:size,sha256:sha256.toLowerCase()}];
  });
  const legacyUrl=env.ANDROID_RELEASE_URL?.trim()||'';
  if(!releaseEntries.length&&legacyUrl){
    let url;try{url=new URL(legacyUrl);}catch{throw Error('ANDROID_RELEASE_URL wajib URL GitHub Releases HTTPS yang valid.');}
    const filename=env.ANDROID_RELEASE_FILENAME?.trim()||'';
    const abi=env.ANDROID_RELEASE_ABI?.trim()||'';
    const size=Number(env.ANDROID_RELEASE_SIZE_BYTES);
    const sha256=env.ANDROID_RELEASE_SHA256?.trim()||'';
    const parts=url.pathname.split('/').filter(Boolean);
    if(url.protocol!=='https:'||url.hostname!=='github.com'||url.username||url.password||url.search||url.hash||parts.length!==6||parts[2]!=='releases'||parts[3]!=='download'||!parts[4]||!/^[a-zA-Z0-9][a-zA-Z0-9._-]*\.apk$/.test(filename)||decodeURIComponent(parts[5])!==filename||!/^\d+\.\d+\.\d+(?:[+-][a-zA-Z0-9._-]+)?$/.test(releaseVersion)||!['universal','arm64-v8a','armeabi-v7a','x86_64'].includes(abi)||!Number.isSafeInteger(size)||size<=0||!/^[a-fA-F0-9]{64}$/.test(sha256))throw Error('Metadata Android Release belum lengkap atau tidak cocok dengan URL aset GitHub.');
    releaseEntries.push({url:url.href,filename,version:releaseVersion,abi,sizeBytes:size,sha256:sha256.toLowerCase()});
  }
  const approved=env.ANDROID_RELEASE_APPROVED==='true';
  const androidRelease={available:approved&&releaseEntries.length>0,releases:releaseEntries,version:releaseVersion,notes:releaseNotes};
  if(approved&&releaseEntries.length===1)Object.assign(androidRelease,releaseEntries[0]);
  return {apiBase:base,siteUrl:env.PUBLIC_SITE_URL?.trim()||'https://bacatepat.web.id/',environment:env.APP_ENV||'development',androidRelease};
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
  await validateDist(dist);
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
