"""Edge synthetic microphone capture and route cleanup on the real mobile UI."""
import json,os,time
from pathlib import Path
os.environ['CAPTURE_BROWSER_EXECUTABLE']='C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe'
os.environ['CAPTURE_BROWSER_PROFILE']=str(Path(__file__).resolve().parents[1]/'.dart_tool/release-blockers-edge')
from release_blockers_e2e import qa,capture,fixture,OUT,login,wait
checks=[]
c=qa.Browser()
c.call('Runtime.enable')
try:
    c.call('Browser.setPermission',{'permission':{'name':'microphone'},'setting':'granted','origin':'http://127.0.0.1:8767'})
    login(c,'siswa',fixture['username'],'QA-only-2026!')
    c.js('docNavigate('+json.dumps('siswa:'+str(fixture['student']))+',"/siswa/rekaman",null)')
    wait(c,'docInspect().texts.some(t=>(t.text==="Buku"||t.text==="bola"))')
    c.js("""window.qaTracks=[];window.qaMedia=[];
      const gum=navigator.mediaDevices.getUserMedia.bind(navigator.mediaDevices);
      navigator.mediaDevices.getUserMedia=async(args)=>{const s=await gum(args);qaTracks.push(...s.getTracks());return s;};
      const originalPlay=HTMLMediaElement.prototype.play;HTMLMediaElement.prototype.play=function(){if(!qaMedia.includes(this))qaMedia.push(this);return originalPlay.apply(this,arguments);};""")
    checks.append({'name':'Edge loads actual oral prompt from API','result':'PASS'})
    c.call('Browser.setPermission',{'permission':{'name':'microphone'},'setting':'denied','origin':'http://127.0.0.1:8767'})
    c.tap('#record-start');wait(c,'docInspect().texts.some(t=>t.text.includes("Izin mikrofon ditolak"))')
    checks.append({'name':'Edge permission denial','result':'PASS'})
    c.call('Browser.setPermission',{'permission':{'name':'microphone'},'setting':'granted','origin':'http://127.0.0.1:8767'})
    c.tap('#record-start');time.sleep(2);c.tap('#record-start');wait(c,'docInspect().texts.some(t=>t.text==="Rekaman siap")')
    assert c.js('qaTracks.length>0 && qaTracks.every(t=>t.readyState==="ended")')
    checks.append({'name':'Edge capture stops microphone tracks','result':'PASS'})
    c.tap('#record-play');time.sleep(.2)
    c.js('docNavigate('+json.dumps('siswa:'+str(fixture['student']))+',"/siswa",null)')
    time.sleep(1.2)
    assert c.js('qaMedia.length>0 && qaMedia.every(a=>a.paused||a.ended)')
    checks.append({'name':'Edge replay stops on route exit','result':'PASS'})
    assert not c.state()['errors'] and not c.runtime_errors
    checks.append({'name':'Edge no unhandled errors','result':'PASS'})
finally:
    (OUT/'edge-recording-results.json').write_text(json.dumps({'microphoneInput':'Synthetic WAV; no physical microphone claim','checks':checks,'runtimeErrors':c.runtime_errors},indent=2),encoding='utf-8')
    c.close();print(json.dumps(checks))
