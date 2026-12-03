"""Capture a small set of frames from the actual new Flutter Web build."""
import base64,json,os,sys,time
from pathlib import Path
sys.path.insert(0,str(Path(__file__).parent))
import browser_qa as qa
qa.BASE='http://127.0.0.1:5175'
os.environ['WEB_QA_PORT']='9454'
out=Path(__file__).resolve().parents[2]/'review/welcome-animation'
b=qa.Browser()
results=[]
try:
    b.size(390,844)
    b.call('Page.navigate',{'url':'http://127.0.0.1:8767/build/welcome-qa/?review='+str(time.time_ns())})
    b.wait("!!document.querySelector('flt-semantics-placeholder')",45)
    b.js("document.querySelector('flt-semantics-placeholder').click()",gesture=True)
    b.wait("document.body.innerText.includes('Lewati')",15)
    start=time.monotonic()
    for offset,name in [(1.0,'flutter-discovery.png'),(3.35,'flutter-identity.png')]:
        time.sleep(max(0,offset-(time.monotonic()-start)))
        r=b.call('Page.captureScreenshot',{'format':'png','clip':{'x':0,'y':0,'width':390,'height':844,'scale':1}})
        (out/name).write_bytes(base64.b64decode(r['data']))
    b.wait("document.body.innerText.includes('Saya Siswa')",12)
    results.append({'name':'actual Flutter Web completion to existing welcome','status':'PASS'})
    results.append({'name':'actual Flutter Web console','status':'PASS' if not b.errors else 'FAIL','errors':b.errors})
finally:b.close()
(out/'flutter-browser-results.json').write_text(json.dumps(results,indent=2),encoding='utf8')
print(results)
assert all(r['status']=='PASS' for r in results)
