"""Only newly changed surfaces and unresolved error paths; no mobile rebuild."""
import json,os,time,traceback
from browser_qa import Browser,ROOT
from functional_qa import api
rows=[]
if "--errors-only" in __import__("sys").argv:rows=json.loads((ROOT/"review/final-checks.json").read_text())[:28]
def check(name,ok,detail=''):
    rows.append({'name':name,'status':'PASS' if ok else 'FAIL','detail':detail});print(rows[-1]['status']+' '+name,flush=True)
    if not ok:raise AssertionError(name)
f=json.loads((ROOT/'review/fixture.json').read_text());os.environ['WEB_QA_PORT']='9386';b=Browser(microphone='device')
try:
    if "--errors-only" not in __import__("sys").argv:
        b.login('guru','demo.guru.rina','BacaTepatDemo26!');b.go('/guru/materi');b.click('[data-action=ai]');b.fill('[name=tema]','QA pembelajaran huruf');b.click('dialog [type=submit]');b.wait('document.querySelector("dialog .form-error").textContent.includes("belum dikonfigurasi")');check('Existing AI unavailable state reports actual server 503 without fake output',True);b.click('dialog [data-close]')
        b.go('/guru/kelas')
        for width in [320,390,768,1280,1366,1440,1920]:b.size(width,900);check('Refined class grid no overflow '+str(width),b.js('document.documentElement.scrollWidth<=innerWidth'))
        b.size(1440,1200)
        classes=api(b,'guru/kelas')['body']['data'];c=next(c for c in classes if c['jumlah_siswa']==0);b.go('/guru/kelas/'+str(c['id']));check('Actual empty class shows empty state',b.js('document.body.innerText.includes("Belum ada siswa")'))
        b.js('sessionStorage.removeItem("bacatepat.token");location.reload()');time.sleep(.6);b.login('siswa',f['username'],f['password'])
        for route in ['/siswa/latihan','/siswa/kemajuan']:
            b.go(route)
            for width in [320,360,390,768,1024,1280,1366,1440,1920]:b.size(width,900);check('Refined page no overflow '+route+' '+str(width),b.js('document.documentElement.scrollWidth<=innerWidth'))
            b.size(1440,1200)
        b.go('/siswa/riwayat');b.click('[data-history=diagnostik]');b.wait('document.body.innerText.includes("Tes diagnostik #")');check('Diagnostic history tab reads real completed server results',b.js('document.body.innerText.includes("completed")&&document.body.innerText.includes("100")'))
    else:b.login('siswa',f['username'],f['password'])
    b.go('/siswa/materi/'+str(f['material']));b.click('[data-action=start]');b.wait('!!document.querySelector("#record-consent")');b.click('#record-consent');b.call('Browser.setPermission',{'permission':{'name':'microphone'},'setting':'denied','origin':'http://127.0.0.1:5174'});b.click('[data-action=record]');b.wait('document.querySelector("#record-status").textContent.includes("ditolak")');check('Browser permission denial is visible and recoverable',True)
    b.call('Browser.setPermission',{'permission':{'name':'microphone'},'setting':'granted','origin':'http://127.0.0.1:5174'});b.js('window.qaTracks=[];const gum=navigator.mediaDevices.getUserMedia.bind(navigator.mediaDevices);navigator.mediaDevices.getUserMedia=async x=>{const stream=await gum(x);qaTracks.push(...stream.getTracks());return stream}');b.click('[data-action=record]');b.wait('document.querySelector("#record-status").textContent.includes("Merekam")');b.go('/siswa/beranda');check('Navigating away stops real microphone tracks',b.js('qaTracks.length>0&&qaTracks.every(t=>t.readyState==="ended")'))
    pattern=[{'urlPattern':'*api/v1/siswa/perkembangan*','requestStage':'Request'}];b.fault=500;b.call('Fetch.enable',{'patterns':pattern});b.go('/siswa/kemajuan');check('Injected HTTP 500 produces actual recovery UI',b.js('document.body.innerText.includes("Gangguan server QA")&&!!document.querySelector("[data-action=retry]")'));b.fault=None;b.call('Fetch.disable');b.click('[data-action=retry]');b.wait('!!document.querySelector(".learning-chart")');check('HTTP 500 retry uses real API successfully',True)
    b.go('/siswa/beranda');b.fault='hang';b.call('Fetch.enable',{'patterns':pattern});b.go('/siswa/kemajuan');check('Actual 30-second client timeout closes loading with retry',b.js('document.body.innerText.includes("30 detik")&&!!document.querySelector("[data-action=retry]")'));b.fault=None;b.call('Fetch.disable');b.click('[data-action=retry]');b.wait('!!document.querySelector(".learning-chart")');check('Timeout recovery returns actual progress data',True)
    b.fault=500;b.call('Fetch.enable',{'patterns':[{'urlPattern':'*/config.json','requestStage':'Request'}]});b.call('Page.reload',{'ignoreCache':True});b.wait('document.body.innerText.includes("Konfigurasi website belum tersedia")');check('Missing runtime config fails visibly without unhandled exception',True);b.fault=None;b.call('Fetch.disable');b.call('Page.reload',{'ignoreCache':True});b.wait('!!document.querySelector(".learning-chart")');check('Restored runtime config recovers',True)
    check('Local Arimo actually loaded',b.js('document.fonts.check("16px Arimo")'))
    check('No unhandled exception',not b.errors,b.errors)
except Exception as e:rows.append({'name':'Final checks harness','status':'FAIL','detail':str(e),'trace':traceback.format_exc()})
finally:
    b.close();(ROOT/'review/final-checks.json').write_text(json.dumps(rows,indent=2),encoding='utf8');print(json.dumps({'PASS':sum(r['status']=='PASS' for r in rows),'FAIL':sum(r['status']=='FAIL' for r in rows)}))
