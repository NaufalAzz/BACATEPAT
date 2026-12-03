"""Focused admin/progress sync checks using the frozen Flutter rendering."""
import os,json,time,traceback
from browser_qa import Browser,ROOT
from cross_platform_qa import login_mobile
results=[]
def check(name,ok,detail=''):
    results.append({'name':name,'status':'PASS' if ok else 'FAIL','detail':detail});print(results[-1]['status']+' '+name,flush=True)
    if not ok:raise AssertionError(name)
f=json.loads((ROOT/'review/fixture.json').read_text());os.environ['WEB_QA_PORT']='9382';w=Browser();m=None
try:
    w.login('guru','demo.guru.rina','BacaTepatDemo26!');w.go('/guru/formulir/siswa?id='+str(f['student']));updated='Siswa Website QA '+f['username'].split('.')[-1]+' Sinkron';w.fill('[name=nama]',updated);w.click('[type=submit]');w.wait('!!document.querySelector(".shell")');check('Website admin updates student through actual form',True)
    w.go('/guru/perkembangan?siswa='+str(f['student']));check('Mobile completed practice score is rendered on website',w.js('document.body.innerText.includes("89")'))
    os.environ['WEB_QA_PORT']='9383';m=Browser();m.rewrite_api=True;m.call('Fetch.enable',{'patterns':[{'urlPattern':'http://127.0.0.1:8008/api/*','requestStage':'Request'}]});m.call('Page.navigate',{'url':'http://127.0.0.1:8767/build/release-blockers-web/'});m.size(390,844);m.wait('(()=>{try{return typeof docInspect==="function"&&docInspect().texts.length>5}catch{return false}})()',90);login_mobile(m,f)
    role='siswa:'+str(f['student']);m.js(f'docNavigate({json.dumps(role)},"/siswa/profil",null)');m.wait(f'docInspect().texts.some(t=>t.text==={json.dumps(updated)})');check('Website admin update visible in mobile after fresh login',True)
    m.js(f'docNavigate({json.dumps(role)},"/siswa/perkembangan",null)');m.wait('docInspect().texts.some(t=>t.text.includes("100"))');check('Website diagnostic progress rendered in frozen mobile UI',True)
    check('No unhandled exception',not m.errors and not w.errors)
except Exception as e:results.append({'name':'Admin sync harness','status':'FAIL','detail':str(e),'trace':traceback.format_exc()})
finally:
    w.close()
    if m:m.close()
    (ROOT/'review/cross-admin-results.json').write_text(json.dumps(results,indent=2),encoding='utf8')
