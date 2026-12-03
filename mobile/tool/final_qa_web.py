"""Actual Chrome QA: routes, local media, failure recovery and live API login."""
import json
import base64
import time
import sys
from pathlib import Path

import capture_mobile_screens as capture

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / 'review/final-qa'
capture.OUT = OUT / 'evidence'
capture.URL = 'http://127.0.0.1:8767/build/final-qa-web/'


class Browser(capture.Capture):
    def __init__(self):
        self.requests = {}
        self.responses = []
        self.runtime_errors = []
        self.inject_status = None
        super().__init__()

    def call(self, method, params=None):
        self.sequence += 1
        identifier = self.sequence
        self.ws.send(json.dumps({'id': identifier, 'method': method, 'params': params or {}}))
        while True:
            event = json.loads(self.ws.recv())
            kind, data = event.get('method'), event.get('params', {})
            if kind == 'Network.loadingFailed':
                self.network.append(data)
            if kind == 'Network.requestWillBeSent':
                self.requests[data['requestId']] = {'url': data['request']['url'], 'method': data['request']['method']}
            if kind == 'Network.responseReceived':
                self.responses.append({'url': data['response']['url'], 'status': data['response']['status']})
            if kind == 'Runtime.exceptionThrown':
                self.runtime_errors.append(data['exceptionDetails'].get('text'))
            if kind == 'Fetch.requestPaused' and self.inject_status:
                self.sequence += 1
                self.ws.send(json.dumps({'id': self.sequence, 'method': 'Fetch.fulfillRequest', 'params': {
                    'requestId': data['requestId'], 'responseCode': 204 if data['request']['method'] == 'OPTIONS' else self.inject_status,
                    'responseHeaders': [{'name': 'Content-Type', 'value': 'application/json'}, {'name': 'Access-Control-Allow-Origin', 'value': 'http://127.0.0.1:8767'}, {'name': 'Access-Control-Allow-Headers', 'value': 'content-type,authorization'}, {'name': 'Access-Control-Allow-Methods', 'value': 'POST,OPTIONS'}],
                    'body': base64.b64encode(b'{"message":"QA simulated server failure"}').decode()}}))
            if event.get('id') == identifier:
                if 'error' in event:
                    raise RuntimeError(event['error'])
                return event.get('result', {})

    def fill(self, key, value):
        pane = self.main_scroll()
        if pane and pane['offset'] > 0:
            self.move(pane['id'], 0)
        self.tap('#' + key)
        self.call('Input.dispatchKeyEvent', {'type': 'keyDown', 'key': 'a', 'code': 'KeyA', 'modifiers': 2, 'windowsVirtualKeyCode': 65})
        self.call('Input.dispatchKeyEvent', {'type': 'keyUp', 'key': 'a', 'code': 'KeyA', 'modifiers': 2, 'windowsVirtualKeyCode': 65})
        self.call('Input.insertText', {'text': value})


def wait(c, expression, timeout=15):
    end = time.monotonic() + timeout
    while time.monotonic() < end:
        if c.js(expression):
            return
        time.sleep(.05)
    raise AssertionError('Timed out: ' + expression)


def live_login(c, results):
    c.js('docNavigate("public","/siswa/login",null)')
    time.sleep(.6)
    c.fill('login-username', 'demo.siswa.andi')
    c.fill('login-password', 'invalid123')
    c.tap('#login-submit')
    wait(c, 'docInspect().texts.some(t=>t.text.includes("salah"))')
    results['checks'].append('Live API invalid login feedback')
    time.sleep(4.2)
    c.inject_status = 500
    c.call('Fetch.enable', {'patterns': [{'urlPattern': '*auth/login', 'requestStage': 'Request'}]})
    c.tap('#login-submit')
    wait(c, 'docInspect().texts.some(t=>t.text.includes("gangguan pada server"))')
    c.call('Fetch.disable')
    c.inject_status = None
    results['checks'].append('Injected HTTP500: informative feedback, no stuck loading')
    time.sleep(4.2)
    c.call('Network.emulateNetworkConditions', {'offline': True, 'latency': 0, 'downloadThroughput': -1, 'uploadThroughput': -1})
    c.tap('#login-submit')
    wait(c, 'docInspect().texts.some(t=>t.text.includes("tidak dapat dihubungi"))')
    results['checks'].append('Offline: informative feedback, no stuck loading')
    time.sleep(4.2)
    c.call('Network.emulateNetworkConditions', {'offline': False, 'latency': 18000, 'downloadThroughput': 64000, 'uploadThroughput': 32000})
    c.tap('#login-submit')
    wait(c, 'docInspect().texts.some(t=>t.text.includes("belum merespons"))', timeout=22)
    results['checks'].append('15-second client timeout recovers controls')
    time.sleep(4.2)
    c.call('Network.emulateNetworkConditions', {'offline': False, 'latency': 250, 'downloadThroughput': 64000, 'uploadThroughput': 32000})
    c.fill('login-password', 'BacaTepatDemo26!')
    c.tap('#login-submit')
    wait(c, 'docInspect().texts.some(t=>t.text==="Andi!")')
    assert not c.state()['errors']
    results['checks'].append('Live Flutter web login -> API -> MySQL student home')
    results['checks'].append('Connection recovery and throttled network login')
    c.tap('Profil')
    wait(c, 'docInspect().texts.some(t=>t.text==="Kenyamanan membaca")')
    results['checks'].append('Live account profile navigation')


def main():
    start = time.monotonic()
    c = Browser()
    resume = '--resume-login' in sys.argv
    results = json.loads((OUT / 'web-e2e-results.json').read_text(encoding='utf-8')) if resume else {'routes': [], 'clips': [], 'checks': [], 'status': 'FAIL'}
    try:
        if resume:
            live_login(c, results)
            results['status'] = 'PASS'
            return
        c.call('Runtime.enable')
        c.call('Performance.enable')
        results['readySeconds'] = round(time.monotonic() - start, 2)
        results['performanceBefore'] = c.call('Performance.getMetrics')
        pages = {p['id']: p for p in c.inventory}
        for page in c.inventory:
            tick = time.monotonic()
            c.go(page, 1 if page['id'] in {'G12', 'G14', 'S5', 'S6'} else None)
            state = c.state()
            results['routes'].append({'id': page['id'], 'path': page['path'],
                'role': page['role'], 'pass': not state['errors'] and bool(state['texts']),
                'errors': state['errors'], 'millisecondsIncludingHarnessWait': round((time.monotonic()-tick)*1000)})
        assert len({r['path'] for r in results['routes']}) == 31
        assert all(r['pass'] for r in results['routes'])
        c.js('''window.qaMedia=[];window.qaEvents=[];window.qaMax=0;
          const QAOriginalAudio=Audio;window.Audio=function(src){const a=new QAOriginalAudio(src);qaMedia.push(a);
          for(const type of ['playing','ended','error'])a.addEventListener(type,()=>{
            qaEvents.push({type,src:a.currentSrc||a.src,error:a.error?.code});
            qaMax=Math.max(qaMax,qaMedia.filter(x=>!x.paused&&!x.ended).length);});return a;};''')
        c.go(pages['S11'])
        assert c.js('qaEvents.length===0')
        results['checks'].append('No autoplay on route entry')
        for letter in 'abcdefghijklmnopqrstuvwxyz':
            before = c.js('qaEvents.length')
            c.tap('#letter-a' if letter == 'a' else '#alphabet-next')
            wait(c, f'qaEvents.slice({before}).some(e=>e.type==="ended")')
            assert not c.js(f'qaEvents.slice({before}).some(e=>e.type==="error")')
            results['clips'].append({'id': letter, 'pass': True})
            before = c.js('qaEvents.length')
            c.tap('#alphabet-example-audio')
            wait(c, f'qaEvents.slice({before}).some(e=>e.type==="ended")')
            assert not c.js(f'qaEvents.slice({before}).some(e=>e.type==="error")')
            results['clips'].append({'id': letter + '-word', 'pass': True})
            print('Played', letter, 'letter + word', flush=True)
        c.tap('#alphabet-replay')
        c.tap('#alphabet-replay')
        c.tap('#alphabet-previous')
        c.tap('#alphabet-example-audio')
        c.go(pages['S2'])
        assert c.js('qaMedia.every(a=>a.paused||a.ended)')
        assert c.js('qaMax') == 1
        assert c.js('qaMedia.every(a=>a.playbackRate===1&&a.volume===1)')
        results['checks'] += ['Replay/rapid selection: max one playing', 'Route cleanup stops playback', 'Playback rate and volume unchanged']
        c.go(pages['S11'])
        c.tap('#filter-vowels')
        assert any(t['text'] == '1/5' for t in c.state()['texts'])
        c.tap('#alphabet-next')
        assert any(t['text'] == '2/5' for t in c.state()['texts'])
        c.tap('#filter-consonants')
        assert any(t['text'] == '1/21' for t in c.state()['texts'])
        results['checks'].append('Vowel/consonant filters and filtered navigation')
        live_login(c, results)
        results['performanceAfter'] = c.call('Performance.getMetrics')
        results['maxActive'] = c.js('qaMax')
        results['mediaEvents'] = c.js('qaEvents')
        results['status'] = 'PASS'
    finally:
        results['networkFailures'] = results.get('networkFailures', []) + c.network
        results['requests'] = results.get('requests', []) + list(c.requests.values())
        results['responses'] = results.get('responses', []) + c.responses
        results['runtimeErrors'] = results.get('runtimeErrors', []) + c.runtime_errors
        results['seconds'] = round(time.monotonic()-start, 2)
        (OUT / 'web-e2e-results.json').write_text(json.dumps(results, indent=2), encoding='utf-8')
        c.close()
        print(json.dumps({'status': results['status'], 'routes': len(results['routes']),
                          'clips': len(results['clips']), 'checks': results['checks']}))


if __name__ == '__main__':
    main()
