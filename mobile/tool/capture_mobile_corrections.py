import json
import time
from capture_mobile_screens import Capture, OUT


def main():
    previous = json.loads((OUT / 'manifest.json').read_text(encoding='utf-8'))
    c = Capture()
    c.records, c.failures = previous['screenshots'], previous['failures']
    pages = {p['id']: p for p in c.inventory}
    try:
        def report():
            c.tap('#preview-report')
            assert any(t['text'] == 'Pratinjau Laporan' for t in c.state()['texts'])
        c.attempt(pages['G16'], '26-dialog-pratinjau-laporan', report, full=False)
        c.go(pages['G5'])
        targets = [t for t in c.state()['texts'] if t['text'] == 'Aksi kelas']
        print('Class action bounds', targets, flush=True)
        t = targets[0]
        point = {'x': t['x'] + t['w'] / 2, 'y': t['y'] + t['h'] / 2}
        c.call('Input.dispatchMouseEvent', dict(type='mouseMoved', **point))
        for kind in ['mousePressed', 'mouseReleased']:
            c.call('Input.dispatchMouseEvent', dict(type=kind, button='left', clickCount=1, **point))
        time.sleep(.6)
        assert any(t['text'] == 'Hapus kelas' for t in c.state()['texts']), 'Class popup not opened'
        c.snap('43-menu-aksi-kelas', 'Menu aksi kelas', full=False)
        c.go(pages['S11'])
        c.tap('#letter-z')
        time.sleep(4)
        if any(t['text'] == 'Hentikan audio' for t in c.state()['texts']): c.tap('Hentikan audio')
        c.snap('38-kenali-huruf-z', 'Kenali Huruf: Z terpilih, pemutaran selesai')
    except Exception as error:
        c.failures.append(dict(c.page, capture='final-correction', reason=str(error)))
        print('FAILED correction', error, flush=True)
    finally:
        c.records = list({r['file']: r for r in c.records}.values())
        c.close()


if __name__ == '__main__':
    main()
