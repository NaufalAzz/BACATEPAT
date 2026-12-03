"""UI integration through real browsers and the existing QA API, never production."""
import json,time,traceback,os
from pathlib import Path
from browser_qa import Browser,OUT,ROOT,compare

RESULTS=[]
def check(name,value,detail=''):
    RESULTS.append({'name':name,'status':'PASS' if value else 'FAIL','detail':detail})
    print(('PASS ' if value else 'FAIL ')+name,flush=True)
    (ROOT/'review/functional-live.json').write_text(json.dumps(RESULTS,indent=2),encoding='utf8')
    if not value:raise AssertionError(name+': '+str(detail))
def api(b,route,method='GET',data=None):
    body=json.dumps(data)
    return b.js(f"(async()=>{{const r=await fetch('/api/v1/{route}',{{method:{json.dumps(method)},headers:{{Accept:'application/json',Authorization:'Bearer '+sessionStorage.getItem('bacatepat.token'),...( {body} ?{{'Content-Type':'application/json'}}:{{}})}},body:{body}?JSON.stringify({body}):undefined}});return {{status:r.status,body:await r.json()}};}})()")
def run(edge=False):
    fixture=json.loads((ROOT/'review/fixture.json').read_text());b=Browser(edge=edge,microphone=True);label='Edge' if edge else 'Chrome'
    try:
        b.login('siswa',fixture['username'],fixture['password']);check(label+' actual student login',True)
        b.go('/siswa/huruf');check(label+' no autoplay before click',b.js("!document.querySelector('.playing')"))
        b.click('[data-filter=vowel]');check(label+' vowel filter has 5 letters',b.js("document.querySelectorAll('[data-letter]').length===5"));b.click('[data-letter=e]');b.wait("document.querySelector('.letter-pair strong').textContent==='E'")
        b.click('[data-filter=consonant]');check(label+' consonant filter has 21 letters',b.js("document.querySelectorAll('[data-letter]').length===21"));b.click('[data-action=next]');check(label+' filter navigation advances to C',b.js("document.querySelector('.letter-pair strong').textContent==='C'"));b.click('[data-action=previous]')
        b.click('[data-play=letters]');b.wait("document.querySelector('.letter-footer').textContent.includes('diputar')||document.querySelector('.letter-footer').textContent.includes('Selesai')");check(label+' local letter playback',True)
        b.click('[data-play=words]');b.wait("document.querySelector('.letter-footer').textContent.includes('diputar')||document.querySelector('.letter-footer').textContent.includes('Selesai')");check(label+' local word playback independent',True)
        # Run actual HTMLMediaElement decoding/playback for all 52 shipped MP3s, without TTS.
        if '--skip-audio' not in __import__('sys').argv:
            actual=b.js("""(async()=>{const hashes=await fetch('/assets/audio-fingerprints.json').then(r=>r.json());const result=[];for(const p of Object.keys(hashes)){result.push(await new Promise(resolve=>{const a=new Audio('/assets/'+p+'?v='+hashes[p]);const timer=setTimeout(()=>{a.pause();resolve({path:p,ok:false,error:'timeout'})},15000);a.onended=()=>{clearTimeout(timer);resolve({path:p,ok:true,duration:a.duration})};a.onerror=()=>{clearTimeout(timer);resolve({path:p,ok:false,error:a.error?.code})};a.play().catch(e=>{clearTimeout(timer);resolve({path:p,ok:false,error:e.name})})}));}return result;})()""")
            (ROOT/'review'/('audio-playback-edge.json' if edge else 'audio-playback-chrome.json')).write_text(json.dumps(actual,indent=2))
            check(label+' all 52 MP3s actually play to ended',len(actual)==52 and all(x['ok'] for x in actual),actual)
        for route in ['beranda','latihan','diagnostik','kemajuan','riwayat','evaluasi','profil']:
            b.go('/siswa/'+route);check(label+' route /siswa/'+route,not b.js("document.body.innerText.includes('Silakan coba kembali')"))
        if not edge:
            b.js(f"sessionStorage.setItem('bacatepat.attempt',JSON.stringify({{id:{fixture['diagnosticAttempt']},kind:'diagnostik'}}))");b.go('/siswa/kerjakan');b.screenshot('07-siswa-pengerjaan-latihan.png')
            for _ in range(4):
                b.click('[data-option="1"]');b.click('[data-action=answer]');time.sleep(.5)
            b.wait("document.body.innerText.includes('Terima kasih sudah belajar')");check('Chrome diagnostic submitted through UI with server closure',True)
            b.go('/siswa/materi/'+str(fixture['material']));b.click('[data-action=start]');b.wait("!!document.querySelector('[data-action=record]')")
            b.click('[data-action=record]');check('Explicit recording consent enforced',b.js("document.querySelector('#notice').textContent.includes('Setujui')"))
            b.click('#record-consent');b.click('[data-action=record]');b.wait("document.querySelector('#record-status').textContent.includes('Merekam')");time.sleep(2);b.click('[data-action=stop]');b.wait("document.querySelector('#record-status').textContent.includes('siap')");check('Browser microphone produces a real ready recording',True)
            b.click('[data-action=replay]');time.sleep(.6);b.click('[data-action=answer]');b.wait("document.body.innerText.includes('Hasil menunggu penilaian guru')");check('Actual microphone WAV upload accepted by FFprobe, attempt waits teacher',True)
            e=api(b,'guru/rekaman');check('Student recording endpoint rejects role access',e['status']==403)
            b.js("sessionStorage.removeItem('bacatepat.token');location.reload()");time.sleep(1);b.login('guru','demo.guru.rina','BacaTepatDemo26!')
            b.go('/guru/rekaman');b.wait("!!document.querySelector('[name=nilai_ketepatan]')");check('Teacher sees latest student upload',b.js(f"document.body.innerText.includes({json.dumps('Siswa Website QA '+fixture['username'].split('.')[-1])})"))
            b.click('[data-action=play]');b.wait("document.querySelector('#play-state').textContent.includes('diputar')||document.querySelector('#play-state').textContent.includes('Selesai')");check('Teacher private recording playback works with bearer fetch',True)
            for key,value in [('nilai_ketepatan','90'),('nilai_kelancaran','80'),('komentar','Rekaman QA dinilai melalui website.'),('saran','Lanjutkan latihan bersama guru.')]:b.fill('[name='+key+']',value)
            b.click('[type=submit]');b.wait("document.querySelector('#notice').textContent.includes('Penilaian tersimpan')");check('Teacher evaluation submitted through actual form',True)
            b.go('/guru/formulir/kelas');name='UI QA '+str(int(time.time()));b.fill('[name=nama_kelas]',name);b.click('[type=submit]');b.wait("!!document.querySelector('.shell')");r=api(b,'guru/kelas');check('Class form saves persistently in shared database',any(c['nama_kelas']==name for c in r['body']['data']))
            for route in ['soal','diagnostik','perkembangan','laporan','pendampingan','siswa/'+str(fixture['student']),'kelas/'+str(fixture['class']),'materi/'+str(fixture['material']),'soal/'+str(fixture['oral']),'diagnostik/'+str(fixture['diagnostic'])]:
                b.go('/guru/'+route);check('Chrome route /guru/'+route,not b.js("document.body.innerText.includes('Silakan coba kembali')"));time.sleep(2)
            b.js("sessionStorage.removeItem('bacatepat.token');location.reload()");time.sleep(1);b.login('siswa',fixture['username'],fixture['password']);b.go('/siswa/evaluasi');check('Student receives actual teacher scores after new login',b.js("document.body.innerText.includes('90')&&document.body.innerText.includes('80')&&document.body.innerText.includes('Rekaman QA dinilai')"))
        # Responsive rendering of real routes. No fake data injection.
        for route in ['/siswa/beranda','/siswa/latihan','/siswa/huruf','/siswa/kemajuan','/siswa/profil']:
            b.go(route)
            for w,h in [(320,844),(360,844),(390,844),(768,1024),(1024,768),(1280,720),(1366,768),(1440,900),(1920,1080)]:
                b.size(w,h);check(label+f' no overflow {route} {w}x{h}',b.js('document.documentElement.scrollWidth<=innerWidth'))
            b.size(1440,1200)
        b.go('/siswa/profil');b.click('[data-pref=large-text]');b.click('[data-pref=reduced-motion]');check(label+' reading preferences functional',b.js("document.body.classList.contains('large-text')&&document.body.classList.contains('reduced-motion')"));b.click('[data-pref=large-text]');b.click('[data-pref=reduced-motion]')
        b.call('Network.emulateNetworkConditions',{'offline':True,'latency':0,'downloadThroughput':-1,'uploadThroughput':-1});b.go('/siswa/kemajuan');check(label+' offline offers actual retry',b.js("!!document.querySelector('[data-action=retry]')"));b.call('Network.emulateNetworkConditions',{'offline':False,'latency':0,'downloadThroughput':-1,'uploadThroughput':-1});b.click('[data-action=retry]');b.wait("!!document.querySelector('.shell')");check(label+' reconnect retry recovers',True)
        check(label+' no unhandled JS exception',not b.errors,b.errors)
    except Exception as e:
        RESULTS.append({'name':label+' harness completion','status':'FAIL','detail':str(e),'trace':traceback.format_exc()})
    finally:
        b.close();(ROOT/'review'/('edge-functional.json' if edge else 'chrome-functional.json')).write_text(json.dumps(RESULTS,indent=2),encoding='utf8')
    print(json.dumps({'PASS':sum(r['status']=='PASS' for r in RESULTS),'FAIL':sum(r['status']=='FAIL' for r in RESULTS)}))
if __name__=='__main__':
    import sys
    run('--edge' in sys.argv)
