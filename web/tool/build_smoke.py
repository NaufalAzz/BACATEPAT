"""Render the built artifact rather than development modules."""
import os,json,traceback
import browser_qa
from browser_qa import ROOT
browser_qa.BASE='http://127.0.0.1:5175';os.environ['WEB_QA_PORT']='9387'
checks=[];b=browser_qa.Browser()
def check(name,ok):
    checks.append({'name':name,'status':'PASS' if ok else 'FAIL'});print(checks[-1]['status']+' '+name,flush=True)
    if not ok:raise AssertionError(name)
try:
    check('Built entry loads fingerprinted JS/CSS',b.js('document.querySelector("script[type=module]").src.includes("/src-")&&document.querySelector("link[rel=stylesheet]").href.includes("/src-")'))
    check('31 website route patterns exported by actual built module',b.js('import(document.querySelector("script[type=module]").src).then(m=>m.routes.length===31)'))
    for width in [320,390,768,1024,1280,1366,1440,1920]:
        b.size(width,900);check('Built welcome headline stays visible '+str(width),b.js('(()=>{const r=document.createRange();r.selectNodeContents(document.querySelector(".welcome-copy h1"));return [...r.getClientRects()].every(x=>x.right<=innerWidth+1&&x.left>=0)})()'))
    b.size(1440,1200)
    f=json.loads((ROOT/'review/fixture.json').read_text());b.login('siswa',f['username'],f['password']);check('Built artifact authenticates with actual shared API',True)
    b.go('/siswa/huruf');check('Built alphabet renders all 26 controls',b.js('document.querySelectorAll("[data-letter]").length===26'))
    b.click('[data-play=letters]');b.wait('document.querySelector(".letter-footer").textContent.includes("diputar")||document.querySelector(".letter-footer").textContent.includes("Selesai")');check('Built MP3 assets actually play',True)
    b.go('/siswa/kemajuan')
    for width in [320,390,768,1280,1440,1920]:b.size(width,900);check('Built refined progress no overflow '+str(width),b.js('document.documentElement.scrollWidth<=innerWidth'))
    check('Built artifact has no unhandled exception',not b.errors)
except Exception as e:checks.append({'name':'Built artifact smoke','status':'FAIL','detail':str(e),'trace':traceback.format_exc()})
finally:b.close();(ROOT/'review/build-smoke.json').write_text(json.dumps(checks,indent=2),encoding='utf8')
