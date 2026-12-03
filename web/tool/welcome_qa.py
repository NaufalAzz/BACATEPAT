"""Targeted real-browser checks; no business data is modified."""
import base64,json,os,sys,time
from pathlib import Path
sys.path.insert(0,str(Path(__file__).parent))
import browser_qa as qa
qa.BASE='http://127.0.0.1:5175'
OUT=Path(__file__).resolve().parents[2]/'review/welcome-animation'
artifacts='--artifacts' in sys.argv
checks=[]
def check(name,condition,detail=None):
    checks.append(dict(name=name,status='PASS' if condition else 'FAIL',detail=detail))
    print(checks[-1],flush=True)
def fresh(b,route='/'):
    b.js("sessionStorage.removeItem('bacatepat.signature.seen');sessionStorage.removeItem('bacatepat.token')")
    b.call('Page.navigate',{'url':qa.BASE+'/?welcomeQA='+str(time.time_ns())+'#'+route})
    b.wait("!!document.querySelector('#main')")
def capture(b,name,w,h):
    if not artifacts:return
    r=b.call('Page.captureScreenshot',{'format':'png','clip':{'x':0,'y':0,'width':w,'height':h,'scale':1}})
    (OUT/name).write_bytes(base64.b64decode(r['data']))
for edge in [False,True]:
    os.environ['WEB_QA_PORT']=str(9451 if edge else 9450)
    b=qa.Browser(edge=edge);label='Edge' if edge else 'Chrome'
    try:
        b.call('Page.addScriptToEvaluateOnNewDocument',{'source':"window.framesQA=[];window.longQA=[];let previous;function sample(t){if(previous)framesQA.push(t-previous);previous=t;if(performance.now()<6000)requestAnimationFrame(sample)}requestAnimationFrame(sample);new PerformanceObserver(l=>longQA.push(...l.getEntries().map(e=>e.duration))).observe({type:'longtask',buffered:true});"})
        b.size(1440,900);fresh(b);b.wait("!!document.querySelector('.signature')")
        check(label+' first entry/inert/skip focus',b.js("document.querySelector('#app').inert&&document.activeElement.matches('.signature-skip')"))
        time.sleep(1.15)
        if not edge:capture(b,'web-discovery.png',1440,900)
        time.sleep(1.8)
        if not edge:capture(b,'web-identity.png',1440,900)
        b.wait("!document.querySelector('.signature')",8)
        check(label+' completion and restored focus',b.js("!document.querySelector('#app').inert&&document.activeElement.id==='main'&&!document.body.classList.contains('signature-open')"))
        metrics=b.js("({frames:framesQA.length,p95:framesQA.toSorted((a,b)=>a-b)[Math.floor(framesQA.length*.95)],over33:framesQA.filter(x=>x>33.4).length,longTasks:longQA})")
        check(label+' measured frame sample',metrics['frames']>0,metrics)
        b.call('Page.reload');b.wait("!!document.querySelector('.welcome-copy')")
        check(label+' repeat entry bypass',b.js("!document.querySelector('.signature')"))
        fresh(b);b.wait("!!document.querySelector('.signature')")
        b.call('Input.dispatchKeyEvent',{'type':'keyDown','key':'Escape','code':'Escape','windowsVirtualKeyCode':27})
        b.call('Input.dispatchKeyEvent',{'type':'keyUp','key':'Escape','code':'Escape','windowsVirtualKeyCode':27})
        check(label+' keyboard skip',b.js("!document.querySelector('.signature')&&!document.querySelector('#app').inert"))
        fresh(b,'/login/siswa');b.wait("!!document.querySelector('form')")
        check(label+' direct login bypass',b.js("!document.querySelector('.signature')&&location.hash==='#/login/siswa'"))
        b.login('siswa','demo.siswa.andi','BacaTepatDemo26!')
        b.js("sessionStorage.removeItem('bacatepat.signature.seen')")
        b.call('Page.navigate',{'url':qa.BASE+'/#/'});b.wait("!!document.querySelector('.welcome-copy')")
        check(label+' authenticated session bypass',b.js("!!sessionStorage.getItem('bacatepat.token')&&!document.querySelector('.signature')"))
        b.call('Emulation.setEmulatedMedia',{'features':[{'name':'prefers-reduced-motion','value':'reduce'}]})
        fresh(b);b.wait("!!document.querySelector('.signature-quiet')")
        first=b.js("document.querySelector('.signature canvas').toDataURL()")
        time.sleep(.1)
        check(label+' reduced motion static frame',first==b.js("document.querySelector('.signature canvas').toDataURL()"))
        b.wait("!document.querySelector('.signature')",3)
        check(label+' reduced motion completes',b.js("!document.querySelector('#app').inert"))
        b.call('Emulation.setEmulatedMedia',{'features':[]})
        for w,h in [(320,568),(390,844),(768,1024),(1200,800)]:
            b.size(w,h);fresh(b);b.wait("!!document.querySelector('.signature')")
            check(f'{label} responsive {w}x{h}',b.js("(()=>{const s=document.querySelector('.signature-skip').getBoundingClientRect();return s.width>=44&&s.height>=44&&s.right<=innerWidth&&s.bottom<=innerHeight&&document.documentElement.scrollWidth<=innerWidth})()"))
            if not edge and w==390:
                time.sleep(3.1);capture(b,'web-phone-identity.png',w,h)
            b.click('.signature-skip')
        fresh(b);b.wait("!!document.querySelector('.signature')")
        b.js("location.hash='/login/guru'")
        b.wait("!!document.querySelector('form')")
        check(label+' navigation cleans overlay',b.js("!document.querySelector('.signature')&&!document.querySelector('#app').inert"))
        fresh(b);b.wait("!!document.querySelector('.signature')")
        b.js("window.dispatchEvent(new PageTransitionEvent('pagehide'))")
        check(label+' pagehide cleanup handler',b.js("!document.querySelector('.signature')&&!document.querySelector('#app').inert"))
        check(label+' no autoplay audio',not any('.mp3' in r['url'] for r in b.responses))
        check(label+' console clean',not b.errors,b.errors)
        b.fault=404
        b.call('Network.setCacheDisabled',{'cacheDisabled':True})
        b.call('Fetch.enable',{'patterns':[{'urlPattern':'*assets/images/reference/brand-student.png'}]})
        fresh(b);b.wait("!document.querySelector('.signature')&&!document.querySelector('#app').inert",3)
        check(label+' missing logo fails open to destination',b.js("!!document.querySelector('.welcome-copy')&&!document.body.classList.contains('signature-open')"))
        b.call('Fetch.disable');b.fault=None
    finally:b.close()
if artifacts:(OUT/'browser-results.json').write_text(json.dumps(checks,indent=2),encoding='utf8')
print('TOTAL',len(checks),'PASS',sum(c['status']=='PASS' for c in checks),'FAIL',sum(c['status']=='FAIL' for c in checks))
assert all(c['status']=='PASS' for c in checks)
