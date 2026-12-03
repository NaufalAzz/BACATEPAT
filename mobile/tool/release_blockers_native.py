"""Drive only the read-only QA emulator on port 5580; deny, then grant the app's microphone prompt."""
import json,os,re,subprocess,threading,time,xml.etree.ElementTree as ET
from pathlib import Path
ROOT=Path(__file__).resolve().parents[1];OUT=ROOT/'review/release-blockers'
ADB='C:/Users/user/AppData/Local/Android/Sdk/platform-tools/adb.exe'
DART='C:/flutter/flutter/bin/cache/dart-sdk/bin/dart.exe'
FLUTTER='C:/flutter/flutter/bin/cache/flutter_tools.snapshot'
SERIAL='emulator-5580'
stop=threading.Event();actions=[]
def adb(*args,timeout=15):
    return subprocess.run([ADB,'-s',SERIAL,*args],capture_output=True,text=True,encoding='utf-8',errors='replace',timeout=timeout)
def permissions():
    while not stop.wait(.5):
        try:
            adb('shell','uiautomator','dump','/sdcard/bacatepat-qa-window.xml')
            xml=adb('shell','cat','/sdcard/bacatepat-qa-window.xml').stdout
            nodes=ET.fromstring(xml).iter('node')
            target=None
            for node in nodes:
                rid=node.attrib.get('resource-id','')
                desired='permission_deny_button' if not actions else 'permission_allow_foreground_only_button'
                if rid.endswith(desired):target=node;break
            if target is None:continue
            bounds=list(map(int,re.findall(r'\d+',target.attrib['bounds'])))
            adb('shell','input','tap',str((bounds[0]+bounds[2])//2),str((bounds[1]+bounds[3])//2))
            actions.append({'action':'deny' if not actions else 'allow','resource':target.attrib['resource-id']})
            time.sleep(1)
        except (ValueError,ET.ParseError,subprocess.TimeoutExpired):pass

def main():
    deadline=time.monotonic()+180
    while time.monotonic()<deadline:
        if adb('shell','getprop','sys.boot_completed').stdout.strip()=='1':break
        time.sleep(2)
    else:raise RuntimeError('Read-only emulator did not finish booting')
    adb('shell','settings','put','global','window_animation_scale','0')
    adb('shell','settings','put','global','transition_animation_scale','0')
    adb('shell','settings','put','global','animator_duration_scale','0')
    adb('shell','pm','revoke','com.example.mobile','android.permission.RECORD_AUDIO')
    adb('shell','pm','clear-permission-flags','com.example.mobile','android.permission.RECORD_AUDIO','user-set','user-fixed')
    fixture=json.loads((OUT/'fixture.json').read_text(encoding='utf-8'))
    worker=threading.Thread(target=permissions,daemon=True);worker.start()
    env=dict(os.environ,CI='true',FLUTTER_SUPPRESS_ANALYTICS='true')
    command=[DART,FLUTTER,'--no-version-check','test','--no-pub','integration_test/release_blockers_test.dart','-d',SERIAL,
        '--dart-define=API_BASE_URL=http://10.0.2.2:8008/api/v1','--dart-define=QA_USERNAME='+fixture['username']]
    try:
        with (OUT/'logs/android-integration.log').open('w',encoding='utf-8') as log:
            result=subprocess.run(command,cwd=ROOT,env=env,stdout=log,stderr=subprocess.STDOUT,timeout=420)
        assert result.returncode==0,'Native integration failed; inspect android-integration.log'
        assert actions and actions[0]['action']=='deny' and any(a['action']=='allow' for a in actions),'OS permission dialogs were not exercised'
    finally:
        stop.set();worker.join(timeout=20)
        (OUT/'android-permission-actions.json').write_text(json.dumps(actions,indent=2),encoding='utf-8')
    print('Android read-only emulator integration passed; physical speech capture remains untested.')
if __name__=='__main__':main()
