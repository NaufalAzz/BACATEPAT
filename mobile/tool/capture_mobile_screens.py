"""Capture the real demo Flutter application through Chrome CDP at 390×844."""
import argparse
import base64
import hashlib
import io
import json
import os
from pathlib import Path
import re
import subprocess
import time
import urllib.request

from PIL import Image
import websocket

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / 'review/screenshots/mobile-390x844'
URL = 'http://127.0.0.1:8767/build/visual-capture/'


class Capture:
    def __init__(self):
        self.sequence = 0
        self.records = []
        self.failures = []
        self.network = []
        self.browser = subprocess.Popen([
            os.environ.get('CAPTURE_BROWSER_EXECUTABLE',str(Path(os.environ['LOCALAPPDATA']) / 'Google/Chrome/Application/chrome.exe')),
            '--headless=new', '--disable-gpu', '--no-first-run', '--no-default-browser-check',
            '--remote-allow-origins=http://localhost', '--remote-debugging-port=9363',
            '--user-data-dir=' + os.environ.get('CAPTURE_BROWSER_PROFILE',str(ROOT / '.dart_tool/mobile-screenshot-chrome')),
            *json.loads(os.environ.get('CAPTURE_CHROME_ARGS','[]')), URL,
        ], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, creationflags=subprocess.CREATE_NO_WINDOW)
        for _ in range(100):
            try:
                pages = json.load(urllib.request.urlopen('http://127.0.0.1:9363/json'))
                page = next(p for p in pages if p.get('url', '').startswith(URL))
                self.ws = websocket.create_connection(page['webSocketDebuggerUrl'], origin='http://localhost', timeout=45)
                break
            except (OSError, StopIteration):
                time.sleep(.3)
        self.call('Emulation.setDeviceMetricsOverride', {'width': 390, 'height': 844, 'deviceScaleFactor': 2, 'mobile': True})
        self.call('Network.enable')
        self.call('Page.navigate', {'url': URL})
        for _ in range(160):
            if self.js('typeof docInspect==="function"&&docInspect().texts.length>5'): break
            time.sleep(.5)
        else:
            raise RuntimeError('Flutter application did not render')
        time.sleep(2)
        self.inventory = self.js('docInventory')

    def call(self, method, params=None):
        self.sequence += 1
        self.ws.send(json.dumps({'id': self.sequence, 'method': method, 'params': params or {}}))
        while True:
            event = json.loads(self.ws.recv())
            if event.get('method') == 'Network.loadingFailed': self.network.append(event['params'])
            if event.get('id') == self.sequence:
                if 'error' in event: raise RuntimeError(event['error'])
                return event.get('result', {})

    def js(self, expression):
        r = self.call('Runtime.evaluate', {'expression': expression, 'returnByValue': True, 'awaitPromise': True})
        if 'exceptionDetails' in r: raise RuntimeError(r['exceptionDetails'])
        return r['result'].get('value')

    def state(self):
        return self.js('docInspect()')

    def go(self, page, argument=None):
        self.page = page
        self.js('docNavigate(' + ','.join(json.dumps(v) for v in [page['role'], page['path'], argument]) + ')')
        time.sleep(.85 if page['id'] != 'W0' else 3.8)

    def png(self):
        return Image.open(io.BytesIO(base64.b64decode(self.call('Page.captureScreenshot', {'format': 'png', 'fromSurface': True})['data']))).convert('RGB')

    def main_scroll(self):
        items = [s for s in self.state()['scrolls'] if s['max'] > 1 and s['w'] > 200 and s['h'] > 100 and s['y'] < 844 and s['y'] + s['h'] > 0]
        return max(items, key=lambda s: s['w'] * min(s['h'], 844)) if items else None

    def move(self, identifier, offset):
        self.js(f'docScroll({identifier},{offset})')
        time.sleep(.18)

    def tap(self, label, contains=False):
        def matches(text):
            return label in text if contains else label == text
        for attempt in range(30):
            state = self.state()
            pane = self.main_scroll()
            navigation = {'Ringkasan', 'Siswa', 'Kelas', 'Materi', 'Lainnya', 'Beranda', 'Belajar', 'Perkembangan', 'Profil'}
            lower = max(5, pane['y']) if pane and label not in navigation else 5
            upper = min(842, pane['y'] + pane['h']) if pane and label not in navigation else 842
            items = [t for t in state['texts'] if matches(t['text']) and t['w'] > 0 and t['h'] > 0
                     and 0 < t['x'] + t['w'] / 2 < 390 and lower < t['y'] + t['h'] / 2 < upper]
            if items:
                t = items[-1]
                point = {'x': t['x'] + t['w'] / 2, 'y': t['y'] + t['h'] / 2}
                for kind in ['mousePressed', 'mouseReleased']:
                    self.call('Input.dispatchMouseEvent', dict(type=kind, button='left', clickCount=1, **point))
                time.sleep(.55)
                return
            scroll = self.main_scroll()
            if not scroll or scroll['offset'] >= scroll['max'] - 1: break
            self.move(scroll['id'], min(scroll['offset'] + scroll['viewport'] * .65, scroll['max']))
        raise RuntimeError('Control unavailable: ' + label)

    def snap(self, name, title=None, full=True):
        state = self.state()
        if state['errors']: raise RuntimeError('Flutter errors: ' + '; '.join(state['errors']))
        scrolling = self.main_scroll() if full else None
        if scrolling:
            self.move(scrolling['id'], 0)
            scrolling = self.main_scroll()
        first = self.png()
        if len(first.getcolors(1000000) or []) < 50: raise RuntimeError('Blank/unfinished capture')
        folder = OUT / self.page['role'] / re.sub(r'[^a-z0-9]+', '-', self.page['group'].lower())
        folder.mkdir(parents=True, exist_ok=True)
        target = folder / (name + '.png')
        segments = []
        if scrolling:
            top = max(0, round(scrolling['y'] * 2))
            bottom = min(1688, round((scrolling['y'] + scrolling['h']) * 2))
            if bottom - top < 200: raise RuntimeError('Invalid scroll viewport')
            parts = [first.crop((0, 0, 780, bottom))]
            for _ in range(80):
                current = self.main_scroll()
                if not current or current['offset'] >= current['max'] - .5: break
                previous = current['offset']
                self.move(current['id'], min(previous + (bottom - top) / 2, current['max']))
                current = self.main_scroll()
                delta = round((current['offset'] - previous) * 2)
                if delta <= 0: break
                if delta > bottom - top + 2: raise RuntimeError('Scroll jump would omit content')
                frame = self.png()
                parts.append(frame.crop((0, bottom - delta, 780, bottom)))
                segments.append({'offset': current['offset'], 'addedPixels': delta})
            else:
                raise RuntimeError('Scroll limit reached; not a complete screenshot')
            parts.append(first.crop((0, bottom, 780, 1688)))
            image = Image.new('RGB', (780, sum(p.height for p in parts)))
            y = 0
            for part in parts:
                image.paste(part, (0, y))
                y += part.height
            first.save(target.with_name(target.stem + '-viewport.png'))
            self.move(self.main_scroll()['id'], 0)
        else:
            image = first
            companion = target.with_name(target.stem + '-viewport.png')
            if companion.exists():
                first.save(companion)
        if self.state()['errors']: raise RuntimeError('Flutter error during scrolling')
        image.save(target, optimize=True)
        record = dict(self.page, title=title or self.page['title'], file=target.relative_to(OUT).as_posix(),
                      width=image.width, height=image.height, fullPage=bool(scrolling), segments=segments,
                      sha256=hashlib.sha256(target.read_bytes()).hexdigest())
        self.records.append(record)
        self.save()
        print(record['file'], f'{image.width}x{image.height}', flush=True)

    def save(self):
        OUT.mkdir(parents=True, exist_ok=True)
        (OUT / 'manifest.json').write_text(json.dumps({'viewport': [390, 844], 'devicePixelRatio': 2,
            'source': 'BacaTepatApp, existing demo mode, Chrome release web rendering',
            'inventory': self.inventory, 'screenshots': self.records, 'failures': self.failures,
            'networkFailures': self.network}, ensure_ascii=False, indent=2) + '\n', encoding='utf-8')

    def attempt(self, page, name, action=None, argument=None, full=True, title=None):
        try:
            self.go(page, argument)
            if action: action()
            self.snap(name, title, full)
        except Exception as error:
            self.failures.append(dict(page, capture=name, reason=str(error)))
            self.save()
            print('FAILED', name, str(error)[:250], flush=True)

    def close(self):
        self.save()
        self.call('Browser.close')
        self.ws.close()
        try: self.browser.wait(timeout=5)
        except subprocess.TimeoutExpired: self.browser.terminate()


def main():
    capture = Capture()
    try:
        by_id = {p['id']: p for p in capture.inventory}
        pages = sorted(capture.inventory, key=lambda p: (p['role'], int(re.search(r'\d+', p['id'])[0])))
        for page in pages:
            argument = 1 if page['id'] in {'G12', 'G14', 'S5', 'S6'} else None
            slug = re.sub(r'[^a-z0-9]+', '-', page['title'].lower()).strip('-')
            capture.attempt(page, f'{int(re.search(r"\d+", page["id"])[0]):02d}-{slug}', argument=argument)
        extras = [
            ('G4', '20-ubah-siswa', 1, None, True),
            ('G7', '21-ubah-materi', 1, None, True),
            ('G18', '22-ubah-kelas', 1, None, True),
            ('G2', '23-menu-lainnya', None, lambda: capture.tap('Lainnya'), False),
            ('G9', '24-dialog-buat-soal', None, lambda: capture.tap('Buat soal'), False),
            ('G17', '25-dialog-ganti-kata-sandi', None, lambda: capture.tap('Ganti kata sandi'), False),
            ('G16', '26-dialog-pratinjau-laporan', None, lambda: capture.tap('Pratinjau', contains=True), False),
            ('G14', '27-pilih-rekomendasi', 1, lambda: capture.tap('Ubah', contains=True), False),
            ('S11', '12-kenali-huruf-vokal', None, lambda: capture.tap('Vokal', contains=True), True),
            ('S11', '13-kenali-huruf-konsonan', None, lambda: capture.tap('Konsonan', contains=True), True),
            ('S5', '14-detail-materi-kata', 3, None, True),
            ('S5', '15-detail-materi-kalimat', 4, None, True),
        ]
        for identifier, name, argument, action, full in extras:
            capture.attempt(by_id[identifier], name, action, argument, full, name.split('-', 1)[1])
        (OUT / 'visible-text-last.json').write_text(json.dumps(capture.state(), ensure_ascii=False, indent=2), encoding='utf-8')
    finally:
        capture.close()


if __name__ == '__main__':
    main()
