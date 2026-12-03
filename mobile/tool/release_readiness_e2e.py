"""Complete real web/API round trip using explicitly synthetic microphone input."""
import json
import argparse
import time
import release_blockers_api as contract
import release_blockers_e2e as existing

OUT = existing.ROOT / 'review/release-readiness'
OUT.mkdir(exist_ok=True)
contract.OUT = OUT


def student_result(c, fixture, check):
    existing.login(c, 'siswa', fixture['username'], 'QA-only-2026!')
    route = 'docNavigate("siswa:'+str(fixture['student'])+'","/siswa/evaluasi",null)'
    c.js(route)
    existing.wait(c, 'docInspect().texts.some(t=>t.text==="Hasil membaca kata")')
    c.tap('Hasil membaca kata')
    existing.wait(c, 'docInspect().texts.some(t=>t.text==="Bacaan dinilai dari rekaman QA.")')
    texts = [t['text'] for t in c.state()['texts']]
    check('Student sees actual teacher comment and scores after fresh login', any('85' in t for t in texts) and any('80' in t for t in texts))
    c.call('Page.reload', {'ignoreCache': True}); time.sleep(3)
    existing.login(c, 'siswa', fixture['username'], 'QA-only-2026!')
    c.js(route)
    existing.wait(c, 'docInspect().texts.some(t=>t.text==="Hasil membaca kata")')
    c.tap('Hasil membaca kata')
    existing.wait(c, 'docInspect().texts.some(t=>t.text==="Bacaan dinilai dari rekaman QA.")')
    check('Student results survive reload/login', True)


def main(resume=False):
    if not resume:
        contract.main()
    fixture = json.loads((OUT / 'fixture.json').read_text(encoding='utf-8'))
    existing.qa.OUT = OUT
    existing.capture.OUT = OUT
    c = existing.qa.Browser()
    c.save = lambda: None  # This run produces JSON evidence, no screenshot collection.
    checks = json.loads((OUT / 'e2e-results.json').read_text(encoding='utf-8'))['checks'][:4] if resume else []

    def check(name, condition):
        checks.append({'name': name, 'result': 'PASS' if condition else 'FAIL'})
        assert condition, name

    login, wait, api = existing.login, existing.wait, existing.api
    try:
        c.call('Runtime.enable')
        if resume:
            student_result(c, fixture, check)
            check('No Flutter error or unhandled JavaScript exception', not c.state()['errors'] and not c.runtime_errors)
            return
        c.call('Browser.setPermission', {'permission': {'name': 'microphone'}, 'setting': 'granted', 'origin': 'http://127.0.0.1:8767'})
        login(c, 'siswa', fixture['username'], 'QA-only-2026!')
        c.js('docNavigate("siswa:'+str(fixture['student'])+'","/siswa/diagnostik",null)')
        wait(c, 'docInspect().texts.some(t=>t.text==="#diagnostic-answer-0")')
        for _ in range(4):
            c.tap('#diagnostic-answer-0'); time.sleep(.4); c.tap('#diagnostic-next'); time.sleep(.5)
        wait(c, 'docInspect().texts.some(t=>t.text==="Jawabanmu sudah terkirim!")')
        check('Diagnostic answers submitted through UI to actual server', True)
        route = next(r['path'] for r in c.js('docInventory') if r['id'] == 'S6')
        c.js('docNavigate("siswa:'+str(fixture['student'])+'",'+json.dumps(route)+','+str(fixture['material'])+')')
        wait(c, 'docInspect().texts.some(t=>t.text==="Rekam bacaan")')
        c.tap('Rekam bacaan'); wait(c, 'docInspect().texts.some(t=>t.text==="#record-start")')
        c.js('window.qaTracks=[];const gum=navigator.mediaDevices.getUserMedia.bind(navigator.mediaDevices);navigator.mediaDevices.getUserMedia=async(a)=>{const s=await gum(a);qaTracks.push(...s.getTracks());return s;}')
        c.tap('#record-start'); time.sleep(2.4); c.tap('#record-start')
        wait(c, 'docInspect().texts.some(t=>t.text==="Rekaman siap")')
        c.tap('#record-play'); time.sleep(3)
        check('Real browser capture/replay with ended microphone tracks', c.js('qaTracks.length>0&&qaTracks.every(t=>t.readyState==="ended")'))
        c.tap('#record-submit'); wait(c, 'docInspect().texts.some(t=>t.text==="Rekaman terkirim")')
        c.tap('#exercise-next'); wait(c, 'docInspect().texts.some(t=>t.text.includes("Menunggu penilaian Guru"))')
        check('Uploaded oral attempt waits for actual teacher', True)
        login(c, 'guru', 'demo.guru.rina', 'BacaTepatDemo26!')
        teacher = api('auth/login', body={'username': 'demo.guru.rina', 'password': 'BacaTepatDemo26!', 'device_name': 'readiness-qa'})['data']['token']
        record = next(r for r in api('guru/rekaman', teacher)['data'] if r['student_id'] == fixture['student'])
        c.js('docNavigate("guru","/guru/rekaman",null)'); time.sleep(1)
        for _ in range(30):
            target = next(t for t in c.state()['texts'] if t['text'] == '#recording-'+str(record['id']))
            if 0 < target['x']+target['w']/2 < 390:
                break
            c.call('Input.synthesizeScrollGesture', {'x': 280, 'y': target['y']+target['h']/2, 'xDistance': -450, 'yDistance': 0, 'gestureSourceType': 'touch'})
            time.sleep(.3)
        c.tap('#recording-'+str(record['id'])); time.sleep(.7)
        c.tap('Putar rekaman'); time.sleep(3)
        c.fill('evaluation-accuracy', '85'); c.fill('evaluation-fluency', '80')
        c.fill('evaluation-comment', 'Bacaan dinilai dari rekaman QA.')
        c.fill('evaluation-advice', 'Berlatih membaca bersama Guru.')
        c.tap('#save-evaluation'); wait(c, 'docInspect().texts.some(t=>t.text==="Evaluasi Guru tersimpan")')
        actual = next(r for r in api('guru/rekaman', teacher)['data'] if r['id'] == record['id'])
        check('Teacher UI evaluation persisted on server', actual['accuracy_score'] == 85 and actual['fluency_score'] == 80)
        student_result(c, fixture, check)
        check('No Flutter error or unhandled JavaScript exception', not c.state()['errors'] and not c.runtime_errors)
        api('auth/logout', teacher, {})
    finally:
        if contract.checks:
            (OUT / 'api-contract-results.json').write_text(json.dumps(contract.checks, indent=2), encoding='utf-8')
        (OUT / 'e2e-results.json').write_text(json.dumps({'microphone': 'Synthetic WAV through real browser capture; not human/native validation', 'checks': checks, 'runtimeErrors': c.runtime_errors, 'responses': c.responses}, indent=2), encoding='utf-8')
        print(json.dumps(checks))
        c.close()


if __name__ == '__main__':
    parser = argparse.ArgumentParser()
    parser.add_argument('--results-only', action='store_true', help='Continue the existing completed QA round trip at the student results modal.')
    main(parser.parse_args().results_only)
