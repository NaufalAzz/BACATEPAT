"""Capture actual Flutter pages and compare equal-size mobile reference exports."""
import json
import os
import time
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageStat

import capture_mobile_screens as capture

ROOT = Path(__file__).resolve().parents[1]
REVIEW = ROOT / os.environ.get('BACATEPAT_REVIEW_DIR', 'review/redesign')
for folder in ['implementation', 'comparison', 'diff']:
    (REVIEW / folder).mkdir(parents=True, exist_ok=True)
capture.OUT = REVIEW / 'implementation'
PAGES = [
    ('public', '01-pembuka', 'W0'),
    ('guru', '01-login-guru', 'G1'), ('guru', '02-ringkasan', 'G2'),
    ('guru', '03-data-siswa', 'G3'), ('guru', '04-data-kelas', 'G5'),
    ('guru', '05-bank-materi', 'G6'), ('guru', '06-evaluasi-rekaman', 'G13'),
    ('guru', '07-menu-lainnya', 'G2'), ('guru', '08-profil-guru', 'G17'),
    ('guru', '09-formulir', 'G4'),
    ('siswa', '01-login-siswa', 'S1'), ('siswa', '02-beranda', 'S2'),
    ('siswa', '03-daftar-latihan', 'S4'), ('siswa', '04-kenali-huruf', 'S11'),
    ('siswa', '05-pengerjaan-latihan', 'S6'), ('siswa', '06-kemajuan', 'S9'),
    ('siswa', '07-profil', 'S10'),
]


def compare(c, role, name):
    record = c.records[-1]
    actual = capture.OUT / record['file']
    viewport = actual.with_name(actual.stem + '-viewport.png')
    if record['fullPage']:
        actual = viewport
    elif viewport.exists():
        viewport.write_bytes(actual.read_bytes())
    reference = ROOT / 'review/redesign/reference/02-mobile-390x844-2x' / role / (name + '-390x844@2x.png')
    a, b = Image.open(reference).convert('RGB'), Image.open(actual).convert('RGB')
    assert a.size == b.size == (780, 1688), (a.size, b.size)
    target = REVIEW / 'comparison' / role
    target.mkdir(parents=True, exist_ok=True)
    side = Image.new('RGB', (1560, 1720), 'white')
    side.paste(a, (0, 32)); side.paste(b, (780, 32))
    draw = ImageDraw.Draw(side)
    draw.text((10, 8), 'REFERENCE', fill='black')
    draw.text((790, 8), 'ACTUAL FLUTTER - DEMO DATA', fill='black')
    side.save(target / (name + '-side-by-side.png'))
    Image.blend(a, b, .5).save(target / (name + '-overlay.png'))
    diff_dir = REVIEW / 'diff' / role
    diff_dir.mkdir(parents=True, exist_ok=True)
    delta = ImageChops.difference(a, b)
    delta.save(diff_dir / (name + '.png'))
    channels = delta.split()
    maximum = ImageChops.lighter(ImageChops.lighter(channels[0], channels[1]), channels[2])
    changed = maximum.point(lambda value: 255 if value > 16 else 0)
    return {'role': role, 'name': name, 'route': record['path'], 'reference': Path(os.path.relpath(reference, REVIEW)).as_posix(),
            'implementation': actual.relative_to(REVIEW).as_posix(), 'mae_0_255': round(sum(ImageStat.Stat(delta).mean) / 3, 3),
            'pixels_difference_gt16_percent': round(ImageStat.Stat(changed).mean[0] / 255 * 100, 2),
            'sameViewport': True, 'sameData': name in {'01-pembuka', '01-login-guru', '01-login-siswa', '04-kenali-huruf'}}


def main():
    c = capture.Capture()
    metrics = []
    try:
        pages = {p['id']: p for p in c.inventory}
        for role, name, identifier in PAGES:
            page = pages[identifier]
            if identifier == 'W0':
                c.page = page
                c.js('docNavigate("public","/welcome",null)')
                time.sleep(.45)
                c.snap(name, full=False)
            else:
                action = (lambda: c.tap('Lainnya')) if name == '07-menu-lainnya' else None
                before = len(c.records)
                c.attempt(page, name, action=action, argument=3 if identifier == 'S6' else None,
                          full=name != '07-menu-lainnya')
                if len(c.records) == before:
                    continue
            metrics.append(compare(c, role, name))
        mapped = {entry[2] for entry in PAGES}
        for page in c.inventory:
            if page['id'] not in mapped:
                c.attempt(page, page['id'].lower() + '-additional-route',
                          argument=1 if page['id'] in {'G12', 'G14', 'S5'} else None)
    finally:
        c.close()
        (REVIEW / 'comparison/metrics.json').write_text(json.dumps(metrics, indent=2), encoding='utf-8')


if __name__ == '__main__':
    main()
