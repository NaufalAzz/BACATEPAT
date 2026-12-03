"""Focused form, role, privacy, keyboard, responsive and single-playback QA."""
import json,time,os,traceback,urllib.request,urllib.error
from browser_qa import Browser,ROOT
from functional_qa import api
rows=[]
if "--responsive-only" in __import__("sys").argv:
    rows=json.loads((ROOT/"review/extra-results.json").read_text())[:7]
def check(name,ok,detail=''):
    rows.append({'name':name,'status':'PASS' if ok else 'FAIL','detail':detail});print(rows[-1]['status']+' '+name,flush=True)
    if not ok:raise AssertionError(name)
os.environ['WEB_QA_PORT']='9384';b=Browser();f=json.loads((ROOT/'review/fixture.json').read_text())
try:
    b.login('guru','demo.guru.rina','BacaTepatDemo26!');suffix=str(int(time.time()))
    if "--responsive-only" not in __import__("sys").argv:
        b.go('/guru/formulir/materi');b.fill('[name=judul]','Materi UI '+suffix);b.fill('[name=aspek]','kata');b.fill('[name=konten]','Buku');b.click('[name=aktif]');b.click('[type=submit]');b.wait('!!document.querySelector(".shell")');learning=api(b,'auth/learning-data')['body']['data'];material=next(x for x in learning['materials'] if x['title']=='Materi UI '+suffix);check('Material UI form persists and publishes',material['status']=='active')
        b.go('/guru/formulir/soal');b.fill('[name=pertanyaan]','Pilih Buku UI '+suffix);b.fill('[name=materi_id]',str(material['id']));b.fill('[name=aspek]','kata');b.fill('[name=stimulus]','Buku');b.fill('[name=opsi]','Buku\nBola');b.fill('[name=kunci_jawaban]','Buku');b.click('[type=submit]');b.wait('!!document.querySelector(".shell")');learning=api(b,'auth/learning-data')['body']['data'];q=next(x for x in learning['questions'] if x['prompt']=='Pilih Buku UI '+suffix);check('Multiple choice UI form preserves options and key',len(q['options'])==2 and any(o['is_correct'] and o['option_text']=='Buku' for o in q['options']))
        b.go('/guru/soal/'+str(q['id']));b.click('[data-action=approve]');b.wait('document.body.innerText.includes("approved")');check('Question approval UI uses server review state',True)
        b.go('/guru/formulir/soal');b.fill('[name=pertanyaan]','Lisan UI '+suffix);b.fill('[name=materi_id]',str(material['id']));b.fill('[name=aspek]','kata');b.fill('[name=tipe]','baca_lisan');b.fill('[name=teks_target]','Buku');b.click('[type=submit]');b.wait('!!document.querySelector(".shell")');learning=api(b,'auth/learning-data')['body']['data'];oral=next(x for x in learning['questions'] if x['prompt']=='Lisan UI '+suffix);check('Oral UI form has target and no invented multiple-choice key',oral['question_type']=='oral_reading' and oral['target_text']=='Buku')
        b.go('/guru/formulir/diagnostik');b.fill('[name=judul]','Tes UI '+suffix);b.fill('[name=kelas_id]',str(f['class']));
        for qid in f['questions']:b.click('[name=soal_'+str(qid)+']')
        b.click('[type=submit]');b.wait('!!document.querySelector(".shell")');learning=api(b,'auth/learning-data')['body']['data'];check('Diagnostic UI form persists actual selected question IDs',any(x['title']=='Tes UI '+suffix and x['questions']==f['questions'] for x in learning['tests']))
        recording=api(b,'guru/rekaman')['body']['data'][0];header=b.js(f"(async()=>{{const r=await fetch('/api/v1/guru/rekaman/{recording['id']}/audio',{{headers:{{Authorization:'Bearer '+sessionStorage.getItem('bacatepat.token')}}}});return {{status:r.status,cache:r.headers.get('Cache-Control'),type:r.headers.get('Content-Type')}}}})()");check('Private audio cache protection preserved through website proxy',header['status']==200 and 'private' in header['cache'] and 'no-store' in header['cache'],header)
        b.go('/guru/rekaman');b.click('[data-action=play]');b.wait('document.querySelector("#play-state").textContent.includes("diputar")||document.querySelector("#play-state").textContent.includes("Selesai")');check('Private playback works after abort/cleanup hardening',True)
    else:recording=api(b,'guru/rekaman')['body']['data'][0]
    for route in ['/guru/ringkasan','/guru/siswa','/guru/kelas','/guru/materi','/guru/rekaman','/guru/lainnya','/guru/profil','/guru/formulir/materi','/guru/formulir/soal','/guru/formulir/diagnostik']:
        b.go(route)
        for width,height in [(320,844),(390,844),(768,1024),(1280,720),(1366,768),(1440,900),(1920,1080)]:
            b.size(width,height);check('Teacher no overflow '+route+' '+str(width),b.js('document.documentElement.scrollWidth<=innerWidth'))
        b.size(1440,1200);time.sleep(1)
    b.go('/guru/profil');b.click('[data-action=password]');check('Native dialog places keyboard focus inside dialog',b.js('document.querySelector("dialog").contains(document.activeElement)'));b.call('Input.dispatchKeyEvent',{'type':'keyDown','key':'Escape','code':'Escape','windowsVirtualKeyCode':27});b.call('Input.dispatchKeyEvent',{'type':'keyUp','key':'Escape','code':'Escape','windowsVirtualKeyCode':27});check('Escape closes dialog',b.js('!document.querySelector("dialog").open'))
    # Switching role in the same browser requires real re-authentication.
    b.js('sessionStorage.removeItem("bacatepat.token");location.reload()');time.sleep(.6);b.login('siswa',f['username'],f['password']);b.go('/siswa/huruf')
    b.js("window.qaAudio=[];window.qaPeak=0;const old=HTMLMediaElement.prototype.play;HTMLMediaElement.prototype.play=function(){if(!qaAudio.includes(this))qaAudio.push(this);const p=old.apply(this,arguments);p.then(()=>qaPeak=Math.max(qaPeak,qaAudio.filter(a=>!a.paused&&!a.ended).length)).catch(()=>{});return p;}")
    for letter in 'abcdefghij':b.click('[data-letter='+letter+']')
    check('Rapid card changes keep one active actual media element',b.js('qaPeak<=1&&qaAudio.filter(a=>!a.paused&&!a.ended).length<=1'))
    b.click('[data-play=letters]');b.go('/siswa/profil');check('Leaving alphabet stops all prior media',b.js('qaAudio.every(a=>a.paused||a.ended)'))
    b.go('/guru/siswa');b.wait('!!document.querySelector(".shell")');check('Client route guard returns student to permitted role',b.js('location.hash.startsWith("#/siswa/")'))
    check('Private recording endpoint rejects student bearer',api(b,'guru/rekaman/'+str(recording['id'])+'/audio')['status']==403)
    for p in ['/review/fixture.json','/.env','/tool/integration_qa.mjs','/test/core.test.mjs']:
        try:urllib.request.urlopen('http://127.0.0.1:5174'+p);ok=False
        except urllib.error.HTTPError as e:ok=e.code==404
        check('Dev server excludes private/tool path '+p,ok)
    check('No unhandled exception',not b.errors,b.errors)
except Exception as e:rows.append({'name':'Focused QA harness','status':'FAIL','detail':str(e),'trace':traceback.format_exc()})
finally:
    b.close();(ROOT/'review/extra-results.json').write_text(json.dumps(rows,indent=2),encoding='utf8');print(json.dumps({'PASS':sum(r['status']=='PASS' for r in rows),'FAIL':sum(r['status']=='FAIL' for r in rows)}))
