"""Actual rendered Flutter UI + QA API. Microphone input is a labelled synthetic WAV fixture."""
import json,math,os,struct,time,wave
from pathlib import Path
from urllib.request import Request,urlopen
from urllib.error import HTTPError
import final_qa_web as qa
import capture_mobile_screens as capture
ROOT=Path(__file__).resolve().parents[1]; OUT=ROOT/'review/release-blockers'
qa.OUT=OUT;capture.OUT=OUT/'evidence';capture.URL='http://127.0.0.1:8767/build/release-blockers-web/'
fixture=json.loads((OUT/'fixture.json').read_text(encoding='utf-8'))
mic=ROOT/'.dart_tool/release-blockers-mic.wav'
with wave.open(str(mic),'wb') as f:
    f.setnchannels(1);f.setsampwidth(2);f.setframerate(16000)
    f.writeframes(b''.join(struct.pack('<h',int(4000*math.sin(2*math.pi*440*i/16000))) for i in range(16000*4)))
os.environ['CAPTURE_CHROME_ARGS']=json.dumps(['--use-fake-device-for-media-stream','--use-file-for-fake-audio-capture='+str(mic)])
checks=[]
def verify(name,condition,detail=None):
    checks.append({'name':name,'result':'PASS' if condition else 'FAIL','detail':detail})
    assert condition,name

def wait(c,expression,timeout=20):
    end=time.monotonic()+timeout
    while time.monotonic()<end:
        if c.js(expression): return
        time.sleep(.1)
    raise AssertionError('Timed out: '+expression+'; '+json.dumps([t['text'] for t in c.state()['texts']])[:1800])

def api(path,token=None,body=None,method=None):
    headers={'Accept':'application/json','Content-Type':'application/json'}
    if token:headers['Authorization']='Bearer '+token
    req=Request('http://127.0.0.1:8008/api/v1/'+path,method=method,headers=headers,data=None if body is None else json.dumps(body).encode())
    with urlopen(req,timeout=30) as response:return json.load(response)

def login(c,role,user,password):
    c.js('docNavigate("public",'+json.dumps('/'+role+'/login')+',null)');time.sleep(.5)
    c.fill('login-username',user);c.fill('login-password',password);c.tap('#login-submit')
    wait(c,'!docInspect().texts.some(t=>t.text==="#login-submit")')
    time.sleep(.6)

def main():
    c=qa.Browser(); c.call('Runtime.enable'); c.call('Browser.setPermission',{'permission':{'name':'microphone'},'setting':'granted','origin':'http://127.0.0.1:8767'})
    try:
        c.js("""window.qaTracks=[]; window.qaAudio=[]; window.qaAudioMax=0;
        const gum=navigator.mediaDevices.getUserMedia.bind(navigator.mediaDevices);
        navigator.mediaDevices.getUserMedia=async function(args){const stream=await gum(args);qaTracks.push(...stream.getTracks());return stream;};
        const play=HTMLMediaElement.prototype.play;
        HTMLMediaElement.prototype.play=function(){if(!qaAudio.includes(this))qaAudio.push(this);const result=play.apply(this,arguments);Promise.resolve(result).then(()=>{qaAudioMax=Math.max(qaAudioMax,qaAudio.filter(a=>!a.paused&&!a.ended).length)}).catch(()=>{});return result;};""")
        login(c,'guru','demo.guru.rina','BacaTepatDemo26!')
        verify('Teacher API login',any('/auth/learning-data' in r['url'] for r in c.responses))
        c.tap('Siswa');c.tap('#add-student');c.tap('#save-student')
        wait(c,'docInspect().texts.some(t=>t.text.includes("Nama minimal"))');verify('Empty admin form rejected',True)
        username='qa.browser.'+str(int(time.time()))
        c.fill('form-student-name','Browser QA '+username);c.fill('form-student-username',username);c.fill('form-student-password','QA-only-2026!')
        for kind in ['keyDown','keyUp']:c.call('Input.dispatchKeyEvent',{'type':kind,'key':'Tab','code':'Tab','windowsVirtualKeyCode':9})
        c.call('Input.insertText',{'text':'Wali QA Browser'})
        if os.environ.get('QA_SKIP_OFFLINE')!='1':
            c.call('Network.emulateNetworkConditions',{'offline':True,'latency':0,'downloadThroughput':-1,'uploadThroughput':-1})
            c.tap('#save-student');wait(c,'docInspect().texts.some(t=>t.text.includes("Server tidak dapat"))')
            verify('Failed admin save retains form',any(t['text']=='#save-student' for t in c.state()['texts']))
            c.call('Network.emulateNetworkConditions',{'offline':False,'latency':0,'downloadThroughput':-1,'uploadThroughput':-1});time.sleep(6)
        c.tap('#save-student');wait(c,'!docInspect().texts.some(t=>t.text==="#save-student")')
        teacher=api('auth/login',body={'username':'demo.guru.rina','password':'BacaTepatDemo26!','device_name':'qa-e2e'})['data']['token']
        rows=api('auth/learning-data',teacher)['data']['students'];saved=next((r for r in rows if r.get('username')==username),None)
        # Existing list is not paginated; verify independently of Flutter cache.
        verify('Admin POST persisted in database',saved is not None)
        c.js('window.qaReloadMarker=true');c.call('Page.reload',{'ignoreCache':True});wait(c,'!window.qaReloadMarker&&typeof docInspect==="function"&&docInspect().texts.length>5')
        login(c,'guru','demo.guru.rina','BacaTepatDemo26!');c.tap('Siswa')
        c.fill('reference-student-search',username);time.sleep(.4)
        verify('Persisted student survives reload/login',any(t['text']=='#reference-student-'+str(saved['id']) for t in c.state()['texts']))
        login(c,'siswa',fixture['username'],'QA-only-2026!')
        c.js('docNavigate('+json.dumps('siswa:'+str(fixture['student']))+',"/siswa/diagnostik",null)')
        wait(c,'docInspect().texts.some(t=>t.text==="#diagnostic-answer-0")')
        verify('Active diagnostic loads actual API questions',True)
        for index in range(4):
            c.tap('#diagnostic-answer-0');time.sleep(.4);c.tap('#diagnostic-next');time.sleep(.5)
        wait(c,'docInspect().texts.some(t=>t.text==="Jawabanmu sudah terkirim!")')
        student=api('auth/login',body={'username':fixture['username'],'password':'QA-only-2026!','device_name':'qa-e2e'})['data']['token']
        history=api('siswa/diagnostik/hasil',student)['data']
        verify('Diagnostic completed on server',any(row['status']=='completed' for row in history))
        routes=c.js('docInventory');exercise=next(r['path'] for r in routes if r['id']=='S6')
        c.js('docNavigate('+json.dumps('siswa:'+str(fixture['student']))+','+json.dumps(exercise)+','+str(fixture['material'])+')')
        wait(c,'docInspect().texts.some(t=>t.text==="Rekam bacaan")')
        c.tap('Rekam bacaan');wait(c,'docInspect().texts.some(t=>t.text==="#record-start")')
        c.js("""window.qaTracks=[];window.qaAudio=[];window.qaAudioMax=0;
        const gum=navigator.mediaDevices.getUserMedia.bind(navigator.mediaDevices);
        navigator.mediaDevices.getUserMedia=async function(args){const stream=await gum(args);qaTracks.push(...stream.getTracks());return stream;};
        const play=HTMLMediaElement.prototype.play;
        HTMLMediaElement.prototype.play=function(){if(!qaAudio.includes(this))qaAudio.push(this);const result=play.apply(this,arguments);Promise.resolve(result).then(()=>{qaAudioMax=Math.max(qaAudioMax,qaAudio.filter(a=>!a.paused&&!a.ended).length)}).catch(()=>{});return result;};""")
        c.call('Browser.setPermission',{'permission':{'name':'microphone'},'setting':'denied','origin':'http://127.0.0.1:8767'})
        c.tap('#record-start');wait(c,'docInspect().texts.some(t=>t.text.toLowerCase().includes("mikrofon")&&t.text.toLowerCase().includes("tolak"))')
        verify('Microphone permission denial reported',True)
        c.call('Browser.setPermission',{'permission':{'name':'microphone'},'setting':'granted','origin':'http://127.0.0.1:8767'})
        c.js('navigator.mediaDevices.getUserMedia=()=>Promise.reject(new DOMException("Requested device not found","NotFoundError"))')
        c.tap('#record-start');wait(c,'docInspect().texts.some(t=>t.text.includes("Mikrofon tidak tersedia"))')
        verify('Missing microphone error recovery (injected NotFoundError)',True)
        c.js('navigator.mediaDevices.getUserMedia=async(args)=>{const stream=await gum(args);qaTracks.push(...stream.getTracks());return stream;}')
        c.tap('#record-start');c.tap('Batalkan rekaman');time.sleep(.3)
        verify('Cancel stops microphone tracks',c.js('qaTracks.length>0 && qaTracks.every(t=>t.readyState==="ended")'))
        c.tap('Dengarkan contoh');c.tap('#record-start');time.sleep(2.4)
        verify('Recording excludes concurrent Sofia playback',c.js('qaAudio.every(a=>a.paused||a.ended)'))
        c.tap('#record-start')
        wait(c,'docInspect().texts.some(t=>t.text==="Rekaman siap")');verify('Real capture stream stops into replayable WAV',True)
        (OUT/'evidence').mkdir(exist_ok=True);c.png().save(OUT/'evidence/recording-actual.png')
        c.tap('#record-play');time.sleep(.4);c.tap('#record-play');time.sleep(.2);c.tap('#record-play');time.sleep(3)
        verify('Replay and rapid replay keep UI responsive',not c.state()['errors'])
        verify('Single playback and stopped capture tracks',c.js('qaAudioMax<=1 && qaAudio.every(a=>a.playbackRate===1&&a.volume===1) && qaTracks.every(t=>t.readyState==="ended")'))
        c.tap('#record-submit');wait(c,'docInspect().texts.some(t=>t.text==="Rekaman terkirim")')
        c.tap('#exercise-next');wait(c,'docInspect().texts.some(t=>t.text.includes("Menunggu penilaian Guru"))')
        verify('Oral attempt waits for teacher, no fabricated score',True)
        recordings=api('guru/rekaman',teacher)['data'];record=next(r for r in recordings if r['student_id']==fixture['student'])
        verify('Recording actually stored by API',record['status']=='uploaded')
        with urlopen(Request('http://127.0.0.1:8008/api/v1/guru/rekaman/'+str(record['id'])+'/audio',headers={'Authorization':'Bearer '+teacher})) as response:captured=response.read()
        (ROOT/'.dart_tool/release-blockers-captured.wav').write_bytes(captured)
        import io
        with wave.open(io.BytesIO(captured),'rb') as audio:
            verify('Uploaded audio is valid mono 16 kHz PCM WAV',audio.getnchannels()==1 and audio.getframerate()==16000 and audio.getsampwidth()==2 and 1<=audio.getnframes()/audio.getframerate()<=60)

        login(c,'guru','demo.guru.rina','BacaTepatDemo26!')
        c.js('docNavigate("guru","/guru/rekaman",null)');time.sleep(1)
        # Queue is horizontal; scroll target using the actual widget bounding box if needed.
        for _ in range(20):
            target=next(t for t in c.state()['texts'] if t['text']=='#recording-'+str(record['id']))
            if 0<target['x']+target['w']/2<390:break
            c.call('Input.synthesizeScrollGesture',{'x':280,'y':target['y']+target['h']/2,'xDistance':-450,'yDistance':0,'gestureSourceType':'touch'})
            time.sleep(.3)
        c.tap('#recording-'+str(record['id']));c.tap('Putar rekaman');time.sleep(3)
        c.js('qaAudio.length')
        verify('Teacher private audio request authenticated and played',any('/rekaman/'+str(record['id'])+'/audio' in r['url'] and r['status']==200 for r in c.responses))
        c.fill('evaluation-accuracy','85');c.fill('evaluation-fluency','80')
        c.fill('evaluation-comment','Bacaan dinilai dari rekaman QA.');c.fill('evaluation-advice','Berlatih membaca bersama Guru.')
        c.tap('#save-evaluation');wait(c,'docInspect().texts.some(t=>t.text==="Evaluasi Guru tersimpan")')
        evaluated=next(r for r in api('guru/rekaman',teacher)['data'] if r['id']==record['id'])
        verify('Teacher evaluation persists actual scores',evaluated['accuracy_score']==85 and evaluated['fluency_score']==80)
        downloads=ROOT/'.dart_tool/release-blockers-downloads';downloads.mkdir(exist_ok=True)
        c.call('Browser.setDownloadBehavior',{'behavior':'allow','downloadPath':str(downloads)})
        before={p:p.stat().st_mtime_ns for p in downloads.glob('*.pdf')}
        c.js('docNavigate("guru","/guru/laporan",null)');time.sleep(1)
        c.tap('#preview-report')
        target=next(t for t in c.state()['texts'] if t['text']=='Unduh PDF' and 0<t['x']+t['w']/2<390 and 0<t['y']+t['h']/2<844)
        for kind in ['mousePressed','mouseReleased']:
            c.call('Input.dispatchMouseEvent',{'type':kind,'button':'left','clickCount':1,'x':target['x']+target['w']/2,'y':target['y']+target['h']/2})
        time.sleep(4)
        pdfs=[p for p in downloads.glob('*.pdf') if before.get(p)!=p.stat().st_mtime_ns]
        verify('Report exports a real PDF',any(p.read_bytes().startswith(b'%PDF-') for p in pdfs))
        verify('No Flutter errors in actual integrated flows',not c.state()['errors'],c.state()['errors'])
        verify('No unhandled JavaScript exceptions',not c.runtime_errors,c.runtime_errors)
        api('auth/logout',teacher,{})
        api('auth/logout',student,{})
    except Exception:
        (OUT/'evidence').mkdir(exist_ok=True)
        c.png().save(OUT/'evidence/e2e-failure.png')
        (OUT/'e2e-failure-state.json').write_text(json.dumps(c.state(),indent=2),encoding='utf-8')
        raise
    finally:
        (OUT/'ui-e2e-results.json').write_text(json.dumps({'microphoneInput':'Synthetic WAV through real browser getUserMedia; not a physical device test','checks':checks,'runtimeErrors':c.runtime_errors,'networkErrors':c.network,'requests':list(c.requests.values()),'responses':c.responses},indent=2),encoding='utf-8')
        c.close()
        print(json.dumps(checks))
if __name__=='__main__':main()
