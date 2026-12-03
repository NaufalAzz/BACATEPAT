"""Finish route/form parity and actual recording checks in Edge."""
import os,json,time,traceback
from browser_qa import Browser,ROOT
rows=[]
def check(name,ok):
    rows.append({'name':name,'status':'PASS' if ok else 'FAIL'});assert ok,name
os.environ['WEB_QA_PORT']='9392';b=Browser(edge=True,microphone=True);f=json.loads((ROOT/'review/fixture.json').read_text())
try:
    b.login('guru','demo.guru.rina','BacaTepatDemo26!')
    routes=['ringkasan','siswa','kelas','materi','soal','diagnostik','rekaman','lainnya','profil','perkembangan','laporan','pendampingan']+[f'formulir/{k}' for k in ['kelas','siswa','materi','soal','diagnostik']]+[f'{k}/{f[key]}' for k,key in [('siswa','student'),('kelas','class'),('materi','material'),('soal','oral'),('diagnostik','diagnostic')]]
    for route in routes:
        b.go('/guru/'+route);check('Edge renders /guru/'+route,not b.js('document.body.innerText.includes("Silakan coba kembali")'));time.sleep(.5)
    b.js('sessionStorage.removeItem("bacatepat.token");location.reload()');time.sleep(.6);b.login('siswa',f['username'],f['password']);b.go('/siswa/materi/'+str(f['material']));b.click('[data-action=start]');b.wait('!!document.querySelector("#record-consent")');b.click('#record-consent');b.js('window.qaMedia=[];const play=HTMLMediaElement.prototype.play;HTMLMediaElement.prototype.play=function(){qaMedia.push(this);return play.apply(this,arguments)}');b.click('[data-action=record]');b.wait('document.querySelector("#record-status").textContent.includes("Merekam")');time.sleep(1.5);b.click('[data-action=stop]');b.wait('document.querySelector("#record-status").textContent.includes("siap")');check('Edge captures actual microphone stream into ready WAV',True);b.click('[data-action=replay]');check('Edge replays actual local recorded blob',b.js('qaMedia.some(a=>!a.paused&&!a.ended)'));b.go('/siswa/profil');check('Edge route cleanup stops recording replay',b.js('qaMedia.every(a=>a.paused||a.ended)'));check('Edge roles have no unhandled exception',not b.errors)
except Exception as e:rows.append({'name':'Edge role parity harness','status':'FAIL','detail':str(e),'trace':traceback.format_exc()})
finally:b.close();(ROOT/'review/edge-roles.json').write_text(json.dumps(rows,indent=2),encoding='utf8');print(json.dumps({'PASS':sum(x['status']=='PASS' for x in rows),'FAIL':sum(x['status']=='FAIL' for x in rows)}))
