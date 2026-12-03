"""Verify the live diagnostic mismatch and collect bounded render metrics."""
import json
import time

from final_qa_forms import api
from final_qa_web import Browser, OUT, wait


def main():
    c = Browser()
    result = {}
    token = None
    try:
        teacher = api('auth/login', body={'username': 'demo.guru.rina', 'password': 'BacaTepatDemo26!', 'device_name': 'qa-fixture'})['data']['token']
        students = api('auth/learning-data', teacher)['data']['students']
        username = next(row['username'] for row in reversed(students) if row['username'].startswith('peer.'))
        api('auth/logout', teacher, {})
        c.js('docNavigate("public","/siswa/login",null)')
        time.sleep(.5)
        c.fill('login-username', username)
        c.fill('login-password', 'BacaTepatDemo26!')
        c.tap('#login-submit')
        wait(c, 'docInspect().texts.some(t=>t.text==="Selamat pagi,")')
        token = api('auth/login', body={'username': username, 'password': 'BacaTepatDemo26!', 'device_name': 'qa-diagnostic'})['data']['token']
        student = api('auth/me', token)['data']['siswa_id']
        active = api('siswa/diagnostik/aktif', token)
        c.js('docNavigate(' + json.dumps('siswa:' + str(student)) + ',"/siswa/diagnostik",null)')
        time.sleep(.7)
        state = c.state()
        empty = any('Belum ada tes diagnostik' in text['text'] for text in state['texts'])
        result.update({'apiHasActiveDiagnostic': bool(active.get('data')), 'uiShowsNoDiagnostic': empty,
                       'flutterErrors': state['errors']})
        if empty and active.get('data'):
            c.page = {'role': 'siswa', 'group': 'Belajar', 'path': '/siswa/diagnostik', 'id': 'S3', 'title': 'Diagnostik'}
            c.snap('h02-active-diagnostic-empty-ui', full=False)
        c.call('Performance.enable')
        result['performanceBefore'] = c.call('Performance.getMetrics')
        for _ in range(10):
            for path in ['/siswa', '/siswa/profil']:
                c.js('docNavigate(' + json.dumps('siswa:' + str(student)) + ',' + json.dumps(path) + ',null)')
                time.sleep(.1)
        result['frameSample'] = c.js('''new Promise(resolve=>{
          const deltas=[];let last;function tick(now){if(last!==undefined)deltas.push(now-last);last=now;
          if(deltas.length===120)resolve({samples:deltas.length,meanMs:deltas.reduce((a,b)=>a+b,0)/deltas.length,
          maxMs:Math.max(...deltas),framesOver50ms:deltas.filter(x=>x>50).length});else requestAnimationFrame(tick);}
          requestAnimationFrame(tick);})''')
        result['performanceAfter'] = c.call('Performance.getMetrics')
        result['runtimeErrors'] = c.runtime_errors
        result['scope'] = 'Headless Chrome, 20 route transitions and 120 idle rAF intervals; not native jank or leak certification.'
        forms_path = OUT / 'forms-e2e-results.json'
        forms = json.loads(forms_path.read_text(encoding='utf-8'))
        forms['diagnosticApiHasData'] = bool(active.get('data'))
        forms['diagnosticUiEmpty'] = empty
        if empty:
            forms['findings'].append({'id': 'QA-H02', 'severity': 'High', 'description': 'Live API active diagnostic not available in Flutter diagnostic UI.'})
        forms_path.write_text(json.dumps(forms, indent=2), encoding='utf-8')
    finally:
        if token:
            api('auth/logout', token, {})
        (OUT / 'diagnostic-performance.json').write_text(json.dumps(result, indent=2), encoding='utf-8')
        c.close()
        print(json.dumps(result))


if __name__ == '__main__':
    main()
