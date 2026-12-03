"""Session cleanup must work even when remote revocation is unreachable."""
import os,json,urllib.request,urllib.error
from browser_qa import Browser,ROOT
os.environ['WEB_QA_PORT']='9391';b=Browser();checks=[]
def check(name,ok):
    checks.append({'name':name,'status':'PASS' if ok else 'FAIL'});assert ok,name
f=json.loads((ROOT/'review/fixture.json').read_text())
try:
    b.login('siswa',f['username'],f['password']);token=b.js('sessionStorage.getItem("bacatepat.token")');b.go('/siswa/profil');b.click('[data-global=logout]');b.click('[data-action=logout-confirm]');b.wait('!!document.querySelector(".welcome-copy")');check('Actual UI logout clears local token',b.js('!sessionStorage.getItem("bacatepat.token")'))
    try:urllib.request.urlopen(urllib.request.Request('http://127.0.0.1:8009/api/v1/auth/me',headers={'Accept':'application/json','Authorization':'Bearer '+token}));revoked=False
    except urllib.error.HTTPError as e:revoked=e.code==401
    check('Actual UI logout revokes server token',revoked)
    b.login('siswa',f['username'],f['password']);b.go('/siswa/profil');b.call('Network.emulateNetworkConditions',{'offline':True,'latency':0,'downloadThroughput':-1,'uploadThroughput':-1});b.click('[data-global=logout]');b.click('[data-action=logout-confirm]');b.wait('!!document.querySelector(".welcome-copy")');check('Offline logout still removes local credentials and private UI',b.js('!sessionStorage.getItem("bacatepat.token")&&location.hash==="#/"'));check('Offline message does not falsely claim remote revocation',b.js('document.querySelector("#notice").textContent.includes("Sesi server belum dapat dicabut")'));check('No unhandled exception',not b.errors)
finally:b.close();(ROOT/'review/logout-results.json').write_text(json.dumps(checks,indent=2),encoding='utf8')
