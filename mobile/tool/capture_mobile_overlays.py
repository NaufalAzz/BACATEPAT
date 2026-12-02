import json
from capture_mobile_screens import Capture, OUT


def main():
    previous = json.loads((OUT / 'manifest.json').read_text(encoding='utf-8'))
    c = Capture()
    c.records, c.failures = previous['screenshots'], previous['failures']
    pages = {p['id']: p for p in c.inventory}

    def bottom():
        panes = [s for s in c.state()['scrolls'] if 0 < s['max'] and 100 < s['w'] < 350 and s['h'] > 100]
        if not panes: raise RuntimeError('Scrollable dialog body not found')
        pane = min(panes, key=lambda s: s['w'])
        c.move(pane['id'], pane['max'])

    try:
        for identifier, name, label in [
            ('G3', '42-menu-aksi-siswa', 'Aksi siswa'),
            ('G5', '43-menu-aksi-kelas', 'Aksi kelas'),
            ('G6', '44-menu-aksi-materi', 'Aksi materi'),
        ]:
            c.attempt(pages[identifier], name, lambda label=label: c.tap(label), full=False)
        c.attempt(pages['G16'], '45-periode-laporan-input-tanggal',
                  lambda: (c.tap('#report-period'), c.tap('Beralih ke masukan')), full=False)
        c.attempt(pages['G9'], '46-dialog-buat-soal-bagian-bawah',
                  lambda: (c.tap('Buat soal'), bottom()), full=False)
        c.attempt(pages['G9'], '47-dialog-soal-baca-lisan',
                  lambda: (c.tap('Buat soal'), bottom(), c.tap('Pilihan ganda'), c.tap('Baca lisan')), full=False)
        c.attempt(pages['G13'], '48-evaluasi-tanpa-persetujuan-ai', lambda: c.tap('Siti Aisyah'))
        c.attempt(pages['S11'], '38-kenali-huruf-z', lambda: c.tap('#letter-z'))
    finally:
        c.records = list({r['file']: r for r in c.records}.values())
        c.close()


if __name__ == '__main__':
    main()
