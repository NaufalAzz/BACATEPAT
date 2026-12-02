"""Extract isolated artwork from the supplied PNGs; never rasterize page UI."""
import json
from collections import Counter
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
SOURCE = ROOT / 'designbaru/01-full-pages'
OUT = ROOT / 'mobile/assets/images/reference'
OUT.mkdir(parents=True, exist_ok=True)

def extract(role, page, box, name, background):
    source = ROOT / 'designbaru/02-mobile-390x844-2x' / role / (page + '-390x844@2x.png')
    original = Image.open(source).convert('RGBA')
    image = original.crop(tuple(round(value * 2) for value in box))
    data = np.array(image)
    # Remove only the known flat canvas, preserving the original antialiased edges.
    rgb = data[:, :, :3].astype(float)
    bg = np.array(background if background else original.convert('RGB').getpixel((0, 0)), float)
    alpha = np.max(np.abs(rgb - bg), axis=2) > 2
    data[:, :, 3] = alpha.astype('uint8') * 255
    if '-nav-' in name:
        foreground = np.array(Counter(map(tuple, data[:, :, :3][alpha])).most_common(1)[0][0], float)
        coverage = np.median(np.abs(rgb - bg) / np.maximum(np.abs(foreground - bg), 1), axis=2).clip(0, 1)
        data[:, :, :3] = foreground.astype('uint8')
        data[:, :, 3] = (coverage * 255).round().astype('uint8')
    if name == 'welcome-books':
        yellow = (data[:, :, 0] > 245) & (data[:, :, 1] > 225) & (data[:, :, 2] < 220)
        data[:100, -140:, 3][yellow[:100, -140:]] = 0
    Image.fromarray(data).save(OUT / (name + '.png'))

extract('guru', '01-login-guru', (24, 126, 198, 175), 'brand-teacher', None)
extract('guru', '01-login-guru', (24, 126, 68, 175), 'mark-teacher', None)
extract('siswa', '02-beranda', (22, 19, 195, 68), 'brand-student', None)
extract('siswa', '02-beranda', (22, 19, 66, 68), 'mark-student', None)
extract('siswa', '02-beranda', (293, 126, 372, 218), 'learner-avatar', None)
extract('siswa', '04-kenali-huruf', (64, 565, 164, 681), 'apple', (237, 246, 240))
extract('public', '01-pembuka', (59, 57, 332, 330), 'welcome-books', None)
for name, top in [('diagnostic', 208), ('recording', 286), ('progress', 364), ('report', 442), ('questions', 520)]:
    extract('guru', '07-menu-lainnya', (20, top, 64, top+44), 'menu-'+name, None)
extract('guru', '07-menu-lainnya', (354, 218, 376, 240), 'arrow-right', None)
extract('guru', '08-profil-guru', (42, 628, 64, 652), 'account-lock', (255, 254, 250))
extract('guru', '08-profil-guru', (42, 703, 64, 727), 'account-logout', (255, 254, 250))
extract('guru', '06-evaluasi-rekaman', (98, 538, 294, 588), 'recording-wave', (255, 254, 250))
for role, page, centers, names in [
    ('siswa', '02-beranda', [48.75, 146.25, 243.75, 341.25], ['home', 'book', 'progress', 'profile']),
    ('guru', '08-profil-guru', [39, 117, 195, 273, 351], ['home', 'students', 'classes', 'book', 'more']),
]:
    for center, name in zip(centers, names):
        extract(role, page, (center-12, 781, center+12, 807), f'{role}-nav-{name}', (255, 254, 250))

audit = []
for path in sorted((ROOT / 'designbaru/02-mobile-390x844-2x').rglob('*.png')):
    im = Image.open(path).convert('RGB')
    colors = Counter(im.getdata()).most_common(8)
    audit.append({'page': path.relative_to(ROOT / 'designbaru').as_posix(),
                  'viewport': [390, 844], 'size': list(im.size),
                  'dominantColors': [{'hex': '#%02X%02X%02X' % color, 'pixels': count} for color, count in colors]})
(ROOT / 'mobile/review/redesign/final/reference-audit.json').write_text(json.dumps(audit, indent=2), encoding='utf-8')
print('Extracted', len(list(OUT.glob('*.png'))), 'original artwork assets; audited', len(audit), 'references')
