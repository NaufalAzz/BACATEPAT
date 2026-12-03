"""Use the frozen, already-built Flutter bundle against the same real QA API."""
import json,time,os,traceback
from browser_qa import Browser,ROOT
checks=[]
def check(name,ok,detail=''):
    checks.append({'name':name,'status':'PASS' if ok else 'FAIL','detail':detail});print(checks[-1]['status']+' '+name,flush=True)
    if not ok:raise AssertionError(name)
def tap(b,label):
    for _ in range(20):
        state=b.js('docInspect()');targets=[t for t in state['texts'] if t['text']==label and t['w']>0 and 0<t['x']+t['w']/2<390 and 0<t['y']+t['h']/2<844]
        if targets:
            t=targets[-1];pos={'x':t['x']+t['w']/2,'y':t['y']+t['h']/2}
            for kind in ['mousePressed','mouseReleased']:b.call('Input.dispatchMouseEvent',{'type':kind,'button':'left','clickCount':1,**pos})
            time.sleep(.4);return
        panes=[s for s in state['scrolls'] if s['max']>1 and s['w']>200]
        if not panes:break
        s=max(panes,key=lambda x:x['w']*x['h']);b.js(f"docScroll({s['id']},{min(s['max'],s['offset']+s['viewport']*.65)})");time.sleep(.2)
    raise RuntimeError('Flutter control unavailable: '+label)
def fill(b,key,value):
    tap(b,'#'+key);b.call('Input.dispatchKeyEvent',{'type':'keyDown','key':'a','code':'KeyA','modifiers':2,'windowsVirtualKeyCode':65});b.call('Input.insertText',{'text':value})
def login_mobile(b,f):
    b.js('docNavigate("public","/siswa/login",null)');time.sleep(.6);fill(b,'login-username',f['username']);fill(b,'login-password',f['password']);tap(b,'#login-submit');b.wait('!docInspect().texts.some(t=>t.text==="#login-submit")');time.sleep(.6)
def main():
    f=json.loads((ROOT/'review/fixture.json').read_text());os.environ['WEB_QA_PORT']='9380';m=Browser(microphone=True);w=None
    try:
        m.rewrite_api=True;m.call('Fetch.enable',{'patterns':[{'urlPattern':'http://127.0.0.1:8008/api/*','requestStage':'Request'}]})
        m.call('Page.navigate',{'url':'http://127.0.0.1:8767/build/release-blockers-web/'});m.size(390,844);m.wait('(()=>{try{return typeof docInspect==="function"&&docInspect().texts.length>5}catch{return false}})()',90)
        login_mobile(m,f);check('Frozen Flutter bundle authenticates on shared QA backend',True)
        role='siswa:'+str(f['student']);m.js(f'docNavigate({json.dumps(role)},"/siswa/evaluasi",null)');m.wait('docInspect().texts.some(t=>t.text==="Hasil membaca kata")');tap(m,'Hasil membaca kata');m.wait('docInspect().texts.some(t=>t.text==="Rekaman QA dinilai melalui website.")');texts=[t['text'] for t in m.js('docInspect()')['texts']];check('Website teacher evaluation is rendered in frozen mobile UI',any('90'in t for t in texts) and any('80'in t for t in texts))
        exercise=next(x['path'] for x in m.js('docInventory') if x['id']=='S6');m.js(f'docNavigate({json.dumps(role)},{json.dumps(exercise)},{f["material"]})');m.wait('docInspect().texts.some(t=>t.text==="Rekam bacaan")');tap(m,'Rekam bacaan');m.wait('docInspect().texts.some(t=>t.text==="#record-start")');m.call('Browser.setPermission',{'permission':{'name':'microphone'},'setting':'granted','origin':'http://127.0.0.1:8767'});tap(m,'#record-start');time.sleep(2.3);tap(m,'#record-start');m.wait('docInspect().texts.some(t=>t.text==="Rekaman siap")');tap(m,'#record-play');time.sleep(2.5);tap(m,'#record-submit');m.wait('docInspect().texts.some(t=>t.text==="Rekaman terkirim")');tap(m,'#exercise-next');m.wait('docInspect().texts.some(t=>t.text.includes("Menunggu penilaian Guru"))');check('Frozen mobile microphone/replay/upload stores actual pending attempt',True)
        os.environ['WEB_QA_PORT']='9381';w=Browser();w.login('guru','demo.guru.rina','BacaTepatDemo26!');w.go('/guru/rekaman');w.wait('!!document.querySelector("[name=nilai_ketepatan]")');check('Mobile upload appears in website teacher review',w.js('document.body.innerText.includes("Buku")'))
        w.click('[data-action=play]');w.wait('document.querySelector("#play-state").textContent.includes("diputar")||document.querySelector("#play-state").textContent.includes("Selesai")')
        for key,value in [('nilai_ketepatan','92'),('nilai_kelancaran','86'),('komentar','Nilai website untuk rekaman mobile QA.'),('saran','Teruskan membaca dengan jelas.')]:w.fill('[name='+key+']',value)
        w.click('[type=submit]');w.wait('document.querySelector("#notice").textContent.includes("Penilaian tersimpan")');check('Website teacher grades recording captured by frozen mobile UI',True)
        m.js(f'docNavigate({json.dumps(role)},"/siswa/evaluasi",null)');m.wait('docInspect().texts.some(t=>t.text==="Hasil membaca kata")');tap(m,'Hasil membaca kata');m.wait('docInspect().texts.some(t=>t.text==="Nilai website untuk rekaman mobile QA.")');check('Cross-client round trip returns real updated feedback to mobile',True)
        check('No unhandled exception in either frontend',not m.errors and not w.errors,{'mobile':m.errors,'website':w.errors})
    except Exception as e:checks.append({'name':'Cross-platform UI harness','status':'FAIL','detail':str(e),'trace':traceback.format_exc()})
    finally:
        m.close()
        if w:w.close()
        (ROOT/'review/cross-platform-results.json').write_text(json.dumps({'mobileBundle':'existing build/release-blockers-web (unchanged)','transport':'QA-only CDP redirects 8008 API requests to existing Laravel worker 8009, same DB port3308; no mocked responses','checks':checks},indent=2),encoding='utf8')
if __name__=='__main__':main()
