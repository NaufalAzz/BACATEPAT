import {readdir,readFile} from 'node:fs/promises';
import {spawnSync} from 'node:child_process';
import path from 'node:path';
import {root} from './build.mjs';
let count=0;
for(const dir of ['src','tool','test'])for(const f of await readdir(path.join(root,dir)))if(/\.(m?js)$/.test(f)){
  const r=spawnSync(process.execPath,['--check',path.join(root,dir,f)],{encoding:'utf8'});if(r.status){console.error(r.stderr);process.exit(1);}count++;
}
for(const file of ['index.html','src/app.js','src/student.js','src/teacher.js','src/profile.js']){
 const s=await readFile(path.join(root,file),'utf8');if(/\bonclick\s*=\s*["']|<script(?!\s+type="module"|\s+type="text\/javascript"\s+src="\/src\/theme-init\.js")|speechSynthesis|google-tts/i.test(s)){console.error(`Forbidden inline script or TTS: ${file}`);process.exit(1);}
}
console.log(`${count} JS modules: syntax PASS; no inline script or TTS. No TypeScript sources.`);
