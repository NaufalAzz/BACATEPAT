"""Remaining admin actions use only the dedicated website QA student."""
import os,json,time,traceback
from browser_qa import Browser,ROOT
from functional_qa import api
rows=[]
if "--resume" in __import__("sys").argv:rows=json.loads((ROOT/"review/admin-actions.json").read_text())[:5]
def check(name,ok,detail=''):
    rows.append({'name':name,'status':'PASS' if ok else 'FAIL','detail':detail});print(rows[-1]['status']+' '+name,flush=True)
    if not ok:raise AssertionError(name)
f=json.loads((ROOT/'review/fixture.json').read_text());os.environ['WEB_QA_PORT']='9388';b=Browser();downloads=ROOT/'.cache'/('downloads-'+str(time.time_ns()));downloads.mkdir(parents=True,exist_ok=True)
try:
    b.login('guru','demo.guru.rina','BacaTepatDemo26!');
    if "--resume" not in __import__("sys").argv:
        b.go('/guru/siswa');suffix=f['username'].split('.')[-1];b.fill('#search',suffix);b.wait('document.querySelectorAll(".list-grid .list-item").length===1');check('Student search crosses pagination through actual server query',any('/guru/siswa?' in r['url'] and 'q='+suffix in r['url'] for r in b.responses));b.click('.list-grid .list-item');b.wait('!!document.querySelector("[data-action=reset]")')
        b.click('[data-action=reset]');b.fill('[name=password_baru]',f['password']);b.click('dialog [type=submit]');b.wait('!document.querySelector("dialog").open');check('Teacher resets only dedicated QA student password',b.js('document.querySelector("#notice").textContent.includes("Kata sandi diperbarui")'))
        b.click('[data-action=consent]');b.click('[name=parent]');b.click('[name=ai]');b.click('dialog [type=submit]');b.wait('document.querySelector("dialog .form-error").textContent.includes("memerlukan persetujuan wali")');check('Invalid AI consent cannot bypass guardian consent',True);b.click('[name=ai]');b.click('[name=parent]');b.click('dialog [type=submit]');b.wait('!document.querySelector("dialog").open');r=api(b,'guru/siswa/'+str(f['student']))['body']['data'];check('Guardian consent remains actual true, AI false',r['parent_consent']==1 and r['ai_consent']==0)
        b.wait('!!document.querySelector("[data-action=recommend]")');b.click('[data-action=recommend]');b.fill('[name=materi_id]',str(f['material']));b.fill('[name=alasan]','Rekomendasi melalui website QA.');b.click('dialog [type=submit]');b.wait('!document.querySelector("dialog").open');check('Recommendation saved through actual teacher form',any(x['student_id']==f['student'] and x['reason']=='Rekomendasi melalui website QA.' for x in api(b,'auth/learning-data')['body']['data']['recommendations']))
    else:b.go('/guru/siswa/'+str(f['student']))
    if 'Selesaikan' in b.js('document.querySelector("[data-action=support]").textContent'):
        b.click('[data-action=support]');b.wait('document.querySelector("[data-action=support]").textContent.includes("Tandai")')
    b.click('[data-action=support]');b.wait('document.querySelector("[data-action=support]").textContent.includes("Selesaikan")');check('Support flag saved on server',api(b,'guru/siswa/'+str(f['student']))['body']['data']['teacher_support_required']==1);b.click('[data-action=support]');b.wait('document.querySelector("[data-action=support]").textContent.includes("Tandai")');check('Support action can be reversed',api(b,'guru/siswa/'+str(f['student']))['body']['data']['teacher_support_required']==0)
    b.go('/guru/profil');b.click('[data-action=edit-profile]');b.click('dialog [type=submit]');b.wait('!document.querySelector("dialog").open');check('Teacher profile form saves actual API response',b.js('document.querySelector("#notice").textContent.includes("Profil tersimpan")'))
    b.wait('!!document.querySelector("[data-pref=large-text]")');check('Preference switches have 44px pointer targets',b.js('[...document.querySelectorAll("[role=switch]")].every(e=>e.getBoundingClientRect().height>=44)'))
    b.go('/guru/laporan');b.fill('[name=reportFrom]','2026-12-03');b.fill('[name=reportTo]','2026-12-02');b.click('[data-action=pdf]');check('Invalid report period blocked before download',b.js('document.querySelector("#notice").textContent.includes("Tanggal akhir")'));b.fill('[name=reportTo]','2026-12-03');b.call('Browser.setDownloadBehavior',{'behavior':'allow','downloadPath':str(downloads)});b.click('[data-action=pdf]')
    for _ in range(60):
        p=downloads/'laporan.pdf'
        if p.exists() and p.read_bytes().startswith(b'%PDF'):break
        time.sleep(.2)
    check('Actual filtered server PDF downloads successfully',p.exists() and p.read_bytes().startswith(b'%PDF'));b.js('document.readyState');check('Date range sent to existing report endpoint',any('/guru/laporan/kelas/' in r['url'] and 'dari=2026-12-03' in r['url'] and r['status']==200 for r in b.responses),[r for r in b.responses if '/guru/laporan/' in r['url']])
    b.go('/guru/soal');b.click('[data-action=ai]');b.fill('[name=tema]','QA kata');b.click('dialog [type=submit]');b.wait('document.querySelector("dialog .form-error").textContent.includes("belum dikonfigurasi")');check('Question AI form follows actual contract and unavailable recovery',True)
    check('No unhandled exception',not b.errors,b.errors)
except Exception as e:rows.append({'name':'Admin actions harness','status':'FAIL','detail':str(e),'trace':traceback.format_exc()})
finally:b.close();(ROOT/'review/admin-actions.json').write_text(json.dumps(rows,indent=2),encoding='utf8');print(json.dumps({'PASS':sum(r['status']=='PASS' for r in rows),'FAIL':sum(r['status']=='FAIL' for r in rows)}))
