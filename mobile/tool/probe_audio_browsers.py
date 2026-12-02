"""Actual user-activation and MP3 playback probe via Chrome DevTools Protocol."""
import json
import os
from pathlib import Path
import subprocess
import time
import urllib.request

import websocket

ROOT = Path(__file__).resolve().parents[1]


def probe(name, executable, port):
    profile = ROOT / '.dart_tool' / ('audio-probe-' + name)
    process = subprocess.Popen([str(executable), '--headless=new', '--disable-gpu',
                                '--no-first-run', '--no-default-browser-check',
                                '--remote-allow-origins=http://localhost',
                                '--remote-debugging-port=' + str(port),
                                '--user-data-dir=' + str(profile),
                                'http://127.0.0.1:8767/tool/audio_probe.html'],
                               stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL,
                               creationflags=subprocess.CREATE_NO_WINDOW)
    ws = None
    sequence = 0
    try:
        pages = []
        for _ in range(60):
            try:
                pages = json.load(urllib.request.urlopen(f'http://127.0.0.1:{port}/json'))
                if any('audio_probe.html' in p.get('url', '') for p in pages): break
            except OSError: pass
            time.sleep(.5)
        page = next(p for p in pages if 'audio_probe.html' in p.get('url', ''))
        ws = websocket.create_connection(page['webSocketDebuggerUrl'], origin='http://localhost', timeout=10)

        def call(method, params=None):
            nonlocal sequence
            sequence += 1
            ws.send(json.dumps({'id': sequence, 'method': method, 'params': params or {}}))
            while True:
                result = json.loads(ws.recv())
                if result.get('id') == sequence:
                    if 'error' in result: raise RuntimeError(result['error'])
                    return result.get('result', {})

        def evaluate(code):
            return call('Runtime.evaluate', {'expression': code, 'returnByValue': True})['result'].get('value')

        for _ in range(60):
            if evaluate('typeof clips !== "undefined" && !!clips'): break
            time.sleep(.25)
        assert evaluate('probe.started') is False, 'Unexpected autoplay'
        call('Input.dispatchMouseEvent', {'type':'mousePressed', 'x':100, 'y':35, 'button':'left', 'clickCount':1})
        call('Input.dispatchMouseEvent', {'type':'mouseReleased', 'x':100, 'y':35, 'button':'left', 'clickCount':1})
        for _ in range(480):
            result = evaluate('probe')
            if result.get('complete'): break
            time.sleep(.5)
        assert result.get('complete'), result
        assert result['activation'] and not result['errors'], result
        assert len(result['clips']) == 52 and all(
            c['started'] and c['ended'] and c['progressed'] for c in result['clips']), result
        result['browser'] = call('Browser.getVersion')
        result['indonesianVoices'] = evaluate("speechSynthesis.getVoices().filter(v => /^id(?:[-_]|$)/i.test(v.lang)).map(v => ({name:v.name,lang:v.lang}))")
        (ROOT / 'review' / f'audio-{name}-playback.json').write_text(json.dumps(result, indent=2) + '\n', encoding='utf-8')
        print(f'{name}: 52/52 started, progressed, ended; real user activation; no autoplay.', flush=True)
    finally:
        if ws:
            try: call('Browser.close')
            except Exception: pass
            ws.close()
        try: process.wait(timeout=5)
        except subprocess.TimeoutExpired: process.terminate()


if __name__ == '__main__':
    probe('chrome', Path(os.environ['LOCALAPPDATA']) / 'Google/Chrome/Application/chrome.exe', 9341)
    probe('edge', Path('C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe'), 9342)
