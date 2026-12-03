"""Focused keyboard, media and remaining-route checks on the release build."""
import json, os, time
import browser_qa
from browser_qa import Browser, ROOT
from refinement_qa import GEOMETRY, SIZES

OUT=ROOT/'review/refinement'
checks=[]
def check(name,ok,detail=None):
    checks.append(dict(name=name,status='PASS' if ok else 'FAIL',detail=detail))
    (OUT/'interactions.json').write_text(json.dumps(checks,indent=2))
    print(('PASS ' if ok else 'FAIL ')+name,flush=True)
    if not ok:raise AssertionError(name+': '+str(detail))

def key(b,key,code,vk):
    for kind in ['keyDown','keyUp']:
        params=dict(type=kind,key=key,code=code,windowsVirtualKeyCode=vk)
        if key=='Enter' and kind=='keyDown':params.update(text='\r',unmodifiedText='\r')
        b.call('Input.dispatchKeyEvent',params)

def api(b,path,data):
    return b.js('(async()=>{const r=await fetch("/api/v1/'+path+'",{method:"POST",headers:{"Content-Type":"application/json",Accept:"application/json",Authorization:"Bearer "+sessionStorage.getItem("bacatepat.token")},body:JSON.stringify('+json.dumps(data)+')});return {status:r.status,body:await r.json()}})()')

def geometry(b,label,route,sizes):
    b.go(route)
    check(label+' render '+route,not b.js("document.body.innerText.includes('Silakan coba kembali')"))
    for w,h in sizes:
        b.size(w,h);g=b.js(GEOMETRY);check(label+f' {route} {w}x{h}',g['noOverflow'] and not g['offscreen'],g)
    b.size(1440,1200)

def run(edge=False):
    label='Edge' if edge else 'Chrome';os.environ['WEB_QA_PORT']='9416' if edge else '9415';b=Browser(edge=edge,microphone=True)
    fixture=json.loads((ROOT/'review/fixture.json').read_text());sizes=[(1440,900),(390,844)] if edge else SIZES
    try:
        geometry(b,label,'/login/guru',sizes)
        b.js('document.querySelector(".skip").focus()');key(b,'Enter','Enter',13)
        check(label+' skip navigation preserves route and focuses main',b.js("location.hash==='#/login/guru'&&document.activeElement.id==='main'"))
        button=b.js("(()=>{const r=document.querySelector('[type=submit]').getBoundingClientRect();return {x:r.x+r.width/2,y:r.y+r.height/2}})()")
        b.call('Input.dispatchMouseEvent',dict(type='mouseMoved',**button));time.sleep(.2)
        check(label+' primary button hover',b.js("getComputedStyle(document.querySelector('[type=submit]')).backgroundColor==='rgb(25, 59, 87)'"))
        b.call('Input.dispatchMouseEvent',dict(type='mousePressed',button='left',clickCount=1,**button));time.sleep(.2)
        check(label+' pressed feedback',b.js("getComputedStyle(document.querySelector('[type=submit]')).transform.includes('2)')"))
        b.call('Input.dispatchMouseEvent',dict(type='mouseReleased',button='left',clickCount=1,**button))
        check(label+' required form prevents empty API submission',b.js("!document.querySelector('form').checkValidity()"))
        b.login('siswa',fixture['username'],fixture['password'])
        module=b.js("import(document.querySelector('script[type=module]').src).then(m=>m.routes)")
        check(label+' 31 route patterns preserved',len(module)==31 and len(set(module))==31)
        b.js("window.qaPlayers=[];window.qaAudio=window.Audio;window.Audio=function(...args){const p=new window.qaAudio(...args);window.qaPlayers.push(p);return p};window.qaStreams=[];const getMedia=navigator.mediaDevices.getUserMedia.bind(navigator.mediaDevices);navigator.mediaDevices.getUserMedia=(...args)=>getMedia(...args).then(s=>{qaStreams.push(s);return s})")
        b.go('/siswa/huruf');check(label+' no autoplay',b.js('qaPlayers.length===0'))
        b.js("document.querySelector('[data-filter=vowel]').focus()");key(b,' ','Space',32)
        check(label+' keyboard filter preserves focus',b.js("document.querySelectorAll('[data-letter]').length===5&&document.activeElement.dataset.filter==='vowel'"))
        b.js("document.querySelector('[data-letter=e]').focus()");key(b,'Enter','Enter',13)
        check(label+' keyboard letter preserves focus',b.js("document.activeElement.dataset.letter==='e'&&document.querySelector('.letter-pair strong').textContent==='E'"))
        b.wait("document.querySelector('.playing')");check(label+' actual playing wave animation',b.js("getComputedStyle(document.querySelector('.waves i')).animationName==='wave'"))
        b.call('Emulation.setEmulatedMedia',{'features':[{'name':'prefers-reduced-motion','value':'reduce'}]})
        check(label+' playing waves respect reduced motion',b.js("getComputedStyle(document.querySelector('.waves i')).animationName==='none'"))
        b.call('Emulation.setEmulatedMedia',{'features':[]})
        b.wait("document.querySelector('.letter-footer').textContent.includes('Selesai')")
        check(label+' actual ended exposes replay',True)
        b.click('[data-play=words]');b.wait("qaPlayers.some(p=>!p.paused)");check(label+' independent word playback',b.js("qaPlayers.filter(p=>!p.paused).length===1&&qaPlayers.at(-1).src.includes('/words/e.mp3')"))
        b.js("for(let i=0;i<10;i++)document.querySelector('[data-play=letters]').click()",gesture=True)
        b.wait("qaPlayers.some(p=>!p.paused)");check(label+' rapid repeat single playback',b.js('qaPlayers.filter(p=>!p.paused).length===1'))
        b.go('/siswa/latihan');check(label+' route exit stops all players',b.js('qaPlayers.every(p=>p.paused)'))
        b.go('/siswa/huruf');b.fault=404;b.call('Fetch.enable',{'patterns':[{'urlPattern':'*audio/alphabet/letters/a.mp3*'}]})
        b.click('[data-play=letters]');b.wait("document.querySelector('.letter-footer').textContent.includes('kode')")
        check(label+' actual decoder error shown',b.js("!document.querySelector('.playing')&&document.querySelector('.letter-footer').textContent.includes('gagal')"))
        b.fault=None;b.call('Fetch.disable');b.click('[data-play=letters]');b.wait("document.querySelector('.playing')")
        check(label+' replay recovers after file load error',True)
        result=api(b,'siswa/latihan/mulai',{'materi_id':fixture['material']})
        check(label+' actual QA oral practice starts',result['status']==200,{'status':result['status']})
        b.js('sessionStorage.setItem("bacatepat.attempt",'+json.dumps(json.dumps({'kind':'latihan','id':result['body']['data']['hasil_id']}))+')')
        geometry(b,label,'/siswa/kerjakan',sizes)
        b.click('#record-consent');b.click('[data-action=record]');b.wait("document.querySelector('#record-status').textContent.includes('Merekam')")
        check(label+' recording indicator follows actual media stream',b.js("document.querySelector('[data-action=record]').disabled&&!document.querySelector('[data-action=stop]').disabled"))
        time.sleep(1.5);b.click('[data-action=stop]');b.wait("document.querySelector('#record-status').textContent.includes('siap')")
        check(label+' real PCM capture ready and replay enabled',b.js("!document.querySelector('[data-action=replay]').disabled"))
        b.click('[data-action=replay]');b.wait("qaPlayers.some(p=>!p.paused)");check(label+' microphone replay single player',b.js('qaPlayers.filter(p=>!p.paused).length===1'))
        b.click('[data-action=cancel]');check(label+' record again clears buffer',b.js("document.querySelector('[data-action=replay]').disabled"))
        b.click('[data-action=record]');b.wait("document.querySelector('#record-status').textContent.includes('Merekam')");b.go('/siswa/beranda')
        check(label+' recording exit cleanup',b.js('qaPlayers.every(p=>p.paused)&&qaStreams.length>0&&qaStreams.every(s=>s.getTracks().every(t=>t.readyState==="ended"))'))
        for route in ['/siswa/materi/'+str(fixture['material']),'/siswa/diagnostik','/siswa/riwayat','/siswa/evaluasi']:geometry(b,label,route,sizes)
        b.js("sessionStorage.removeItem('bacatepat.token');location.hash='/';location.reload()");b.wait("document.querySelector('.welcome-copy')");b.login('guru','demo.guru.rina','BacaTepatDemo26!')
        for route in ['/guru/siswa/'+str(fixture['student']),'/guru/kelas/'+str(fixture['class']),'/guru/materi/'+str(fixture['material']),'/guru/soal','/guru/soal/'+str(fixture['oral']),'/guru/diagnostik','/guru/diagnostik/'+str(fixture['diagnostic']),'/guru/perkembangan','/guru/laporan','/guru/pendampingan',*['/guru/formulir/'+k for k in ['siswa','materi','soal','diagnostik']]]:geometry(b,label,route,sizes)
        b.go('/guru/profil');b.click('[data-action=edit-profile]')
        for w,h in sizes:
            b.size(w,h);g=b.js("(()=>{const r=document.querySelector('dialog').getBoundingClientRect();return {ok:r.left>=0&&r.right<=innerWidth&&r.top>=0&&r.bottom<=innerHeight,box:r.toJSON()}})()");check(label+f' dialog fits {w}x{h}',g['ok'],g)
        key(b,'Escape','Escape',27)
        check(label+' edit dialog focus returns',b.js("document.activeElement.matches('[data-action=edit-profile]')"))
        check(label+' no unhandled exception',not b.errors,b.errors)
    finally:b.close()

if __name__=='__main__':
    browser_qa.BASE='http://127.0.0.1:5175'
    import sys
    if '--edge' in sys.argv and (OUT/'interactions.json').exists():checks.extend(json.loads((OUT/'interactions.json').read_text()))
    run('--edge' in sys.argv)
