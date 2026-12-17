import http from 'node:http';
import https from 'node:https';
import path from 'node:path';
import {readFile,stat} from 'node:fs/promises';
import {assets,config,root} from './build.mjs';
const release=process.argv.includes('--release');
const dir=release?path.join(root,'dist'):root;
const cfg=config();
if(!release) await assets(path.join(root,'.cache'));
const upstream=new URL(process.env.API_UPSTREAM||'http://127.0.0.1:8000');
if(process.env.APP_ENV==='production'&&(!process.env.API_UPSTREAM||upstream.protocol!=='https:'||/^(localhost|127\.|0\.|\[::1\])/.test(upstream.hostname)))throw Error('API_UPSTREAM production wajib URL HTTPS existing yang valid.');
const types={'.html':'text/html; charset=utf-8','.css':'text/css; charset=utf-8','.js':'text/javascript; charset=utf-8','.json':'application/json; charset=utf-8','.png':'image/png','.ttf':'font/ttf','.txt':'text/plain; charset=utf-8','.md':'text/plain; charset=utf-8','.mp3':'audio/mpeg','.wav':'audio/wav'};
const server=http.createServer(async(req,res)=>{
  res.setHeader('X-Content-Type-Options','nosniff');
  res.setHeader('Referrer-Policy','same-origin');
  res.setHeader('Permissions-Policy','microphone=(self), camera=(), geolocation=()');
  res.setHeader('Content-Security-Policy',`default-src 'self'; script-src 'self'; style-src 'self'; img-src 'self' data: blob:; font-src 'self'; connect-src 'self' ${/^https:\/\//.test(cfg.apiBase)?new URL(cfg.apiBase).origin:''}; media-src 'self' blob: https:; frame-src https://www.youtube-nocookie.com; object-src 'none'; base-uri 'self'; frame-ancestors 'none'`);
  if(req.url.startsWith('/api/v1/')) {
    const client=upstream.protocol==='https:'?https:http;
    const proxy=client.request(new URL(req.url,upstream),{method:req.method,headers:{...req.headers,host:upstream.host,origin:upstream.origin}},r=>{res.writeHead(r.statusCode,r.headers);r.pipe(res);});
    proxy.setTimeout(30000,()=>proxy.destroy(Error('API timeout')));
    proxy.on('error',()=>{if(!res.headersSent){res.writeHead(502,{'Content-Type':'application/json'});res.end(JSON.stringify({message:'Server API tidak dapat dihubungi. Coba lagi.'}));}else res.destroy();});
    req.pipe(proxy);return;
  }
  try {
    let p=decodeURIComponent(new URL(req.url,'http://localhost').pathname);
    const source=release?/^\/src-[a-f0-9]{16}\//.test(p):p.startsWith('/src/');
    const privatePath=p.split('/').some(segment=>segment.startsWith('.'))||/^\/(tool|test|review|dist)(\/|$)/.test(p);
    const publicPath=source||p.startsWith('/assets/')||['/','/index.html','/config.json','/asset-version.json'].includes(p)||!path.extname(p);
    if(privatePath||!publicPath){res.writeHead(404);res.end();return;}
    if(p==='/config.json'&&!release){res.setHeader('Content-Type','application/json');res.end(JSON.stringify(cfg));return;}
    const base=!release&&p.startsWith('/assets/')?path.join(root,'.cache'):dir;
    let file=path.resolve(base,'.'+p);
    if(file!==base&&!file.startsWith(base+path.sep)){res.writeHead(403);res.end();return;}
    try{if(!(await stat(file)).isFile())throw Error();}catch{if(path.extname(p)){res.writeHead(404);res.end();return;}file=path.join(dir,'index.html');}
    res.setHeader('Content-Type',types[path.extname(file)]||'application/octet-stream');
    res.setHeader('Cache-Control','no-cache');
    res.end(await readFile(file));
  }catch{res.writeHead(400);res.end('Permintaan tidak valid');}
});
server.listen(Number(process.env.PORT||5174),process.env.HOST||'127.0.0.1',()=>console.log(`BACATEPAT ${release?'preview':'development'} http://${process.env.HOST||'127.0.0.1'}:${process.env.PORT||5174}; shared API ${upstream.origin}`));
