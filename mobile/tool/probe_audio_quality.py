"""Compare direct playback and the production WebAlphabetPlayer in real browsers."""
import json
import base64
import hashlib
import os
from pathlib import Path
import subprocess
import time
import urllib.request
import urllib.parse

import websocket

ROOT = Path(__file__).resolve().parents[1]


def probe(name, executable, port):
    process = subprocess.Popen([str(executable), '--headless=new', '--disable-gpu',
                                '--no-first-run', '--no-default-browser-check',
                                '--remote-allow-origins=http://localhost',
                                '--remote-debugging-port=' + str(port),
                                '--user-data-dir=' + str(ROOT / '.dart_tool' / ('quality-' + name)),
                                'http://127.0.0.1:8767/tool/alphabet_audio_review.html'],
                               stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL,
                               creationflags=subprocess.CREATE_NO_WINDOW)
    ws = None
    sequence = 0
    network = []
    urls = {}
    try:
        for _ in range(100):
            try:
                pages = json.load(urllib.request.urlopen(f'http://127.0.0.1:{port}/json'))
                page = next((p for p in pages if 'alphabet_audio_review.html' in p.get('url', '')), None)
                if page: break
            except OSError: pass
            time.sleep(.3)
        ws = websocket.create_connection(page['webSocketDebuggerUrl'], origin='http://localhost', timeout=30)

        def call(method, params=None):
            nonlocal sequence
            sequence += 1
            ws.send(json.dumps({'id': sequence, 'method': method, 'params': params or {}}))
            while True:
                result = json.loads(ws.recv())
                if result.get('method') == 'Network.requestWillBeSent':
                    params = result['params']
                    urls[params['requestId']] = params['request']['url']
                if result.get('method') == 'Network.loadingFailed':
                    params = result['params']
                    network.append(dict(params, url=urls.get(params['requestId'])))
                if result.get('id') == sequence:
                    if 'error' in result: raise RuntimeError(result['error'])
                    return result.get('result', {})

        def evaluate(code):
            result = call('Runtime.evaluate', {'expression': code, 'returnByValue': True, 'awaitPromise': True})
            if 'exceptionDetails' in result: raise RuntimeError(result['exceptionDetails'])
            return result['result'].get('value')

        def click(selector):
            point = evaluate('(()=>{const b=document.querySelector(' + json.dumps(selector) +
                             ');for(let p=b.parentElement;p;p=p.parentElement)if(p.tagName==="DETAILS")p.open=true;b.scrollIntoView({block:"center"});const r=b.getBoundingClientRect();'
                             'return {x:r.x+r.width/2,y:r.y+r.height/2};})()')
            for kind in ['mousePressed', 'mouseReleased']:
                call('Input.dispatchMouseEvent', dict(type=kind, button='left', clickCount=1, **point))

        call('Network.enable')
        for _ in range(160):
            if evaluate('typeof appReady!=="undefined"&&appReady&&document.querySelectorAll("#clips section").length===52'):
                break
            time.sleep(.5)
        assert evaluate('appReady'), 'Production-player bridge did not become ready'
        assert evaluate('reviewState.starts') == 0, 'Unexpected autoplay'
        layout = {}
        for width in [390, 1280]:
            call('Emulation.setDeviceMetricsOverride', {'width': width, 'height': 900,
                                                        'deviceScaleFactor': 1, 'mobile': width < 600})
            time.sleep(.2)
            layout[str(width)] = evaluate('document.documentElement.scrollWidth <= innerWidth')
            assert layout[str(width)], 'Review page overflows'
            if name == 'chrome':
                screenshot = call('Page.captureScreenshot', {'format': 'png'})['data']
                target = ROOT / f'review/screenshots/audio-review-{width}.png'
                target.parent.mkdir(exist_ok=True)
                target.write_bytes(base64.b64decode(screenshot))
        evaluate('frame.contentWindow.eval(`window.reviewMedia=[];window.reviewMaxActive=0;const OriginalAudio=Audio;window.Audio=function(src){const a=new OriginalAudio(src);reviewMedia.push(a);a.addEventListener("playing",()=>{reviewMaxActive=Math.max(reviewMaxActive,reviewMedia.filter(x=>!x.paused&&!x.ended).length+(parent.eval("audio").paused?0:1));});return a;};`)')
        if any(os.environ.get(key) == '1' for key in ('AUDIO_REVIEW_ALTERNATIVE', 'AUDIO_REVIEW_PRODUCTION', 'AUDIO_REVIEW_ENDINGS', 'AUDIO_REVIEW_REVISIONS', 'AUDIO_REVIEW_FINAL')):
            from probe_alternative_audio import check_alternative
            check_alternative(name, ROOT, evaluate, click, layout,
                              production=os.environ.get('AUDIO_REVIEW_PRODUCTION') == '1',
                              endings=os.environ.get('AUDIO_REVIEW_ENDINGS') == '1',
                              revisions=os.environ.get('AUDIO_REVIEW_REVISIONS') == '1',
                              final=os.environ.get('AUDIO_REVIEW_FINAL') == '1')
            return
        playback = []
        for key in ['b', 'h', 'w', 'k']:
            for mode in ['direct', 'app']:
                before = evaluate('reviewState.ends')
                path = f'assets/audio/alphabet/letters/{key}.mp3'
                click(f'[data-mode="{mode}"][data-path="{path}"]')
                for _ in range(80):
                    result = evaluate('reviewState')
                    if result['ends'] > before and result['state'] == 'idle': break
                    assert not result['errors'], result
                    time.sleep(.1)
                assert result['ends'] > before, result
                playback.append({'id': key, 'mode': mode, 'completed': True})
        # Actual production media objects must retain normal speed and volume.
        media = evaluate('frame.contentWindow.reviewMedia.map(a=>({src:a.src,rate:a.playbackRate,volume:a.volume}))')
        assert len(media) >= 4 and all(m['rate'] == 1 and m['volume'] == 1 for m in media), media
        selector = '[data-mode="app"][data-path="assets/audio/alphabet/letters/b.mp3"]'
        for _ in range(6): click(selector)
        click('#stop')
        time.sleep(.4)
        assert evaluate('frame.contentWindow.reviewMedia.every(a=>a.paused) && audio.paused')
        assert evaluate('frame.contentWindow.reviewMaxActive') == 1, 'Overlapping production playback'
        evaluate('frame.contentWindow.reviewRace("assets/audio/alphabet/letters/b.mp3","assets/audio/alphabet/letters/h.mp3")')
        simultaneous = evaluate('frame.contentWindow.reviewMedia.filter(a=>!a.paused&&!a.ended).length')
        race = {'simultaneousActive': simultaneous,
                'maximumActive': evaluate('frame.contentWindow.reviewMaxActive')}
        if os.environ.get('AUDIO_RACE_BASELINE') == '1':
            (ROOT / f'review/context-race-before-{name}.json').write_text(json.dumps(race, indent=2))
            print(name, 'before fix:', race, flush=True)
            return
        assert race['maximumActive'] == 1 and simultaneous <= 1, race
        click('#stop')
        context = json.loads((ROOT / 'review/context-audio/latest.json').read_text())
        context_playback = []
        for sample in context['samples']:
            kinds = ['path', 'wavPath'] + (['rawPath', 'rawWavPath'] if sample['id'] == 'b' else [])
            for kind in kinds:
                for mode in ['direct', 'app']:
                    before = evaluate('reviewState.ends')
                    click(f'[data-mode="{mode}"][data-path="{sample[kind]}"]')
                    for _ in range(180):
                        result = evaluate('reviewState')
                        assert not result['errors'], result
                        if result['ends'] > before and result['state'] == 'idle': break
                        time.sleep(.1)
                    assert result['ends'] > before, result
                    context_playback.append({'id': sample['id'], 'format': kind, 'mode': mode, 'completed': True})
        media = evaluate('frame.contentWindow.reviewMedia.map(a=>({src:a.src,rate:a.playbackRate,volume:a.volume}))')
        assert all(m['rate'] == 1 and m['volume'] == 1 for m in media), media
        # Released elements have their src removed; compare the live final revision.
        current = next(m for m in reversed(media) if m['src'])
        parsed = urllib.parse.urlparse(current['src'])
        source = ROOT / parsed.path.removeprefix('/assets/')
        assert urllib.parse.parse_qs(parsed.query)['v'] == [hashlib.sha256(source.read_bytes()).hexdigest()]
        # A mismatched server/cache response must never start playback.
        starts = evaluate('reviewState.starts')
        evaluate('window.savedRevision=revisions.get("assets/audio/alphabet/letters/b.mp3");revisions.set("assets/audio/alphabet/letters/b.mp3","0".repeat(64))')
        click(selector)
        for _ in range(40):
            if evaluate('reviewState.state') == 'error': break
            time.sleep(.1)
        assert evaluate('reviewState.state==="error"&&reviewState.errors.some(e=>e.includes("Hash tidak cocok"))')
        assert evaluate('reviewState.starts') == starts
        evaluate('revisions.set("assets/audio/alphabet/letters/b.mp3",savedRevision);reviewState.errors=[]')
        click('#stop')
        decoder = evaluate('decodeReviewAssets()')
        ffmpeg = json.loads((ROOT / 'review/audio-quality-audit.json').read_text())['clips']
        for key, decoded in decoder.items():
            assert not decoded['nonfinite'] and not decoded['clipped'], (key, decoded)
            assert abs(decoded['rmsDbfs'] - ffmpeg[key]['rmsDbfs']) < 1, (key, decoded, ffmpeg[key])
        assert len(decoder) == 52
        click(selector)
        for _ in range(50):
            if evaluate('reviewState.state') == 'playing': break
            time.sleep(.05)
        assert evaluate('reviewState.state') == 'playing'
        evaluate('frame.contentWindow.dispatchEvent(new Event("pagehide"))')
        time.sleep(.2)
        assert evaluate('frame.contentWindow.reviewMedia.every(a=>a.paused)'), 'Page-exit cleanup failed'
        click('#stop')
        report = {'playback': playback, 'rapidReplayStopped': True, 'productionMedia': media,
                  'concurrentPlay': race,
                  'contextPlayback': context_playback, 'revisionVerified': True, 'mismatchedHashRejected': True,
                  'pageExitCleanup': True,
                  'reviewLayoutNoOverflow': layout,
                  'decoderComparison': decoder, 'humanListeningReview': False,
                  'limitations': 'Decoder/transport comparison does not capture loudspeakers or prove perceptual quality.'}
        (ROOT / f'review/audio-quality-{name}.json').write_text(json.dumps(report, indent=2) + '\n')
        print(name, '8 current + 20 context MP3/WAV direct/production plays; rapid stop/concurrency/hash/page-exit checks passed; 52 decoder comparisons passed.', flush=True)
    finally:
        prefix = 'letter-revisions' if os.environ.get('AUDIO_REVIEW_REVISIONS') == '1' else ('letter-endings' if os.environ.get('AUDIO_REVIEW_ENDINGS') == '1' else ('sofia-production' if os.environ.get('AUDIO_REVIEW_PRODUCTION') == '1' else ('alternative' if os.environ.get('AUDIO_REVIEW_ALTERNATIVE') == '1' else 'audio-quality')))
        if os.environ.get('AUDIO_REVIEW_FINAL') == '1': prefix = 'final-letters'
        (ROOT / f'review/{prefix}-{name}-network.json').write_text(json.dumps(network, indent=2))
        if ws:
            try: call('Browser.close')
            except Exception: pass
            ws.close()
        try: process.wait(timeout=5)
        except subprocess.TimeoutExpired: process.terminate()


if __name__ == '__main__':
    probe('chrome', Path(os.environ['LOCALAPPDATA']) / 'Google/Chrome/Application/chrome.exe', 9351)
    probe('edge', Path('C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe'), 9352)
