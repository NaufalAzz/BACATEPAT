"""Collect live API/UI evidence for administration and diagnostic gaps."""
import json
import time
from urllib.request import Request, urlopen

from final_qa_web import Browser, OUT, wait


def api(path, token=None, body=None):
    headers = {'Accept': 'application/json', 'Content-Type': 'application/json'}
    if token:
        headers['Authorization'] = 'Bearer ' + token
    with urlopen(Request('http://127.0.0.1:8008/api/v1/' + path, headers=headers,
                         data=None if body is None else json.dumps(body).encode()), timeout=20) as response:
        return json.load(response)


def main():
    c = Browser()
    result = {'checks': [], 'findings': []}
    try:
        c.js('docNavigate("public","/guru/login",null)')
        time.sleep(.6)
        c.fill('login-username', 'demo.guru.rina')
        c.fill('login-password', 'BacaTepatDemo26!')
        c.tap('#login-submit')
        wait(c, 'docInspect().texts.some(t=>t.text==="Yang perlu perhatian hari ini.")')
        result['checks'].append('Teacher live API login')
        c.tap('Siswa')
        c.tap('#add-student')
        c.tap('#save-student')
        wait(c, 'docInspect().texts.some(t=>t.text.includes("Nama minimal"))')
        result['checks'].append('Teacher empty student form rejected')
        suffix = str(int(time.time()))
        username = 'qa.ui.' + suffix
        c.fill('form-student-name', 'QA UI Student')
        c.fill('form-student-username', username)
        c.fill('form-student-password', 'QA-only-2026!')
        for kind in ['keyDown', 'keyUp']:
            c.call('Input.dispatchKeyEvent', {'type': kind, 'key': 'Tab', 'code': 'Tab', 'windowsVirtualKeyCode': 9})
        c.call('Input.insertText', {'text': 'QA Guardian'})
        c.tap('#save-student')
        wait(c, 'docInspect().texts.some(t=>t.text==="Semua siswa")')
        token = api('auth/login', body={'username': 'demo.guru.rina', 'password': 'BacaTepatDemo26!', 'device_name': 'qa-evidence'})['data']['token']
        saved = api('guru/siswa?search=' + username, token)['data']
        # Check the actual API payload rather than trusting a success snackbar.
        rows = saved if isinstance(saved, list) else saved.get('data', [])
        persisted = any(row.get('username') == username for row in rows)
        writes = [request for request in c.requests.values()
                  if request['method'] == 'POST' and '/guru/siswa' in request['url']]
        if not persisted and not writes:
            result['findings'].append({'id': 'QA-H01', 'severity': 'High',
                'description': 'Student form returns to list after local save; no API write, no persisted student.',
                'persisted': False, 'apiWrites': len(writes)})
            c.page = {'role': 'guru', 'group': 'Siswa', 'path': '/guru/siswa', 'id': 'G3', 'title': 'Data siswa'}
            c.snap('h01-student-local-save', full=False)
        api('auth/logout', token, {})
        c.js('docNavigate("public","/siswa/login",null)')
        time.sleep(.6)
        c.fill('login-username', 'demo.siswa.andi')
        c.fill('login-password', 'BacaTepatDemo26!')
        c.tap('#login-submit')
        wait(c, 'docInspect().texts.some(t=>t.text==="Andi!")')
        token = api('auth/login', body={'username': 'demo.siswa.andi', 'password': 'BacaTepatDemo26!', 'device_name': 'qa-evidence'})['data']['token']
        active = api('siswa/diagnostik/aktif', token)
        # The direct link preserves the authenticated session; docNavigate would reset it.
        c.js('location.hash="/siswa/diagnostik"')
        time.sleep(1)
        state = c.state()
        empty = any('Belum ada tes diagnostik' in text['text'] for text in state['texts'])
        if active.get('data') and empty:
            result['findings'].append({'id': 'QA-H02', 'severity': 'High',
                'description': 'API has an active diagnostic but Flutter shows no available diagnostic.'})
            c.page = {'role': 'siswa', 'group': 'Belajar', 'path': '/siswa/diagnostik', 'id': 'S3', 'title': 'Diagnostik'}
            c.snap('h02-active-diagnostic-empty-ui', full=False)
        result['diagnosticApiHasData'] = bool(active.get('data'))
        result['diagnosticUiEmpty'] = empty
        api('auth/logout', token, {})
        result['runtimeErrors'] = c.runtime_errors
    finally:
        (OUT / 'forms-e2e-results.json').write_text(json.dumps(result, indent=2), encoding='utf-8')
        c.close()
        print(json.dumps(result))


if __name__ == '__main__':
    main()
