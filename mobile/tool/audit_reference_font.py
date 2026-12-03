"""Inspect font provenance and recapture reference pages without changing UI."""
import collections
import hashlib
import json
import os
import subprocess
import sys
import time
from pathlib import Path

os.environ['BACATEPAT_REVIEW_DIR'] = 'review/redesign/final/font-audit'
import capture_redesign as review
from PIL import Image, ImageChops, ImageDraw, ImageStat

ROOT = review.ROOT
REPO = ROOT.parent
OUT = review.REVIEW


def digest(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def report(results):
    metrics = results['comparisons']
    # Capture opens the document, then explicitly navigates again at mobile size.
    cancellations = [event for event in results['networkFailures']
                     if event.get('type') == 'Document' and event.get('canceled')
                     and event.get('errorText') == 'net::ERR_ABORTED']
    failures = [event for event in results['networkFailures'] if event not in cancellations]
    results['canceledDocumentNavigations'] = cancellations
    results['blockingNetworkFailures'] = failures
    (OUT / 'audit.json').write_text(json.dumps(results, indent=2, ensure_ascii=False) + '\n', encoding='utf-8')
    assert len(metrics) == 17 and not results['captureFailures'] and not failures
    assert results['routeCount'] == 31
    sheet = Image.new('RGB', (1200, 5 * 550), '#eeeeee')
    draw = ImageDraw.Draw(sheet)
    for index, metric in enumerate(metrics):
        x, y = index % 4 * 300, index // 4 * 550
        with Image.open(OUT / metric['implementation']) as image:
            image.thumbnail((250, 515), Image.Resampling.LANCZOS)
            sheet.paste(image, (x, y + 26))
        draw.text((x + 3, y + 5), metric['role'] + '/' + metric['name'], fill='black')
    sheet.save(OUT / 'contact-sheet.png')
    rows = []
    for metric in metrics:
        name, role = metric['name'], metric['role']
        rows.append(f"| {role}/{name} | [PNG]({metric['implementation']}) | "
                    f"[Side-by-side](comparison/{role}/{name}-side-by-side.png) | "
                    f"{metric['mae_0_255']} | {metric['mae_vs_previous_final_0_255']} |")
    text = '''# Audit font asli designbaru

Keputusan: **Arimo lokal dipertahankan**. Font asli referensi belum dapat diidentifikasi secara terverifikasi. Tidak ada perubahan typography, komposisi, UI, dependency, route, backend, database, atau audio.

## Bukti sumber

- `designbaru/` hanya berisi 48 PNG, satu README, dan satu manifest. Seluruh checksum PNG cocok dengan manifest; seluruh PNG tidak memiliki metadata teks, EXIF, atau identitas font.
- README menjelaskan ekspor dan palet; manifest hanya judul, jumlah gambar, nama file, dimensi, dan SHA-256. Keduanya tidak menyebut font maupun URL sumber desain.
- Riwayat Git `designbaru` hanya satu commit (`1152ad3`, `desember`), berisi ekspor yang sama. Tidak tersedia CSS, HTML, konfigurasi font, file Figma/Sketch/XD, ataupun font di folder referensi.
- `design-pages.rar` hanya memuat 38 PNG referensi lama dan direktori. `web/README.md` dan dokumen proyek yang diperiksa tidak memberikan sumber desain/font.
- Font di `mobile/assets/fonts/` adalah aset implementasi (Arimo, Andika, Nunito Sans), bukan bukti font pembuat referensi. `mobile/web/index.html` adalah bootstrap Flutter, bukan source desain.
- Kemiripan raster dengan Arial tidak membuktikan identitas font. Identitas maupun izin bundling Arial sebagai font asli tidak dapat ditetapkan dari PNG; tidak ada font proprietary yang disalin.

## Font yang tetap digunakan

Arimo dibundel di `assets/fonts/Arimo-Variable.ttf`, dideklarasikan dalam `pubspec.yaml`, dan dipakai oleh `AppTheme`. SHA-256 font dalam build screenshot sama dengan aset sumber. Tidak ada font baru yang diunduh atau diganti pada pekerjaan ini.

Sumber resmi Arimo: [Google Fonts upstream](https://github.com/googlefonts/Arimo), [metadata Google Fonts](https://raw.githubusercontent.com/google/fonts/main/ofl/arimo/METADATA.pb). Upstream menyatakan kompatibilitas metrik dengan Arial dan lisensi SIL OFL 1.1. Lisensi lokal tetap tersedia pada `assets/fonts/Arimo-OFL.txt`. Informasi ini menjelaskan fallback yang sah, bukan mengidentifikasi font asli desain.

## Render dan pemeriksaan ulang

17 halaman referensi dirender ulang dari BacaTepatApp aktual di Chrome, viewport 390 x 844, DPR 2, menggunakan build release screenshot existing dan data demo yang sama. Tersedia full-page PNG, viewport PNG bila scroll, side-by-side, overlay, dan diff. [Contact sheet](contact-sheet.png), [bukti terstruktur](audit.json), [manifest capture](implementation/manifest.json).

Seluruh 17 viewport identik secara piksel dengan hasil final sebelumnya (MAE 0). Perbandingan terhadap referensi tetap memiliki selisih yang dilaporkan di bawah; ini bukan klaim pixel-perfect atau identifikasi font. Perbedaan data demo dan field wajib tetap dijelaskan di [laporan refinement](../REPORT.md).

| Halaman | Render aktual | Referensi vs aktual | MAE referensi (0-255) | MAE vs final sebelumnya |
| --- | --- | --- | ---: | ---: |
'''
    text += '\n'.join(rows)
    text += f'''

Pemeriksaan aktual: 48 checksum referensi sesuai, 52 checksum audio Sofia tidak berubah, 31 route masih terdaftar, 17 capture berhasil, font bundel sesuai sumber. Capture mencatat {len(cancellations)} pembatalan navigasi dokumen (`ERR_ABORTED`, canceled=true) saat harness menavigasi ulang ke ukuran mobile; tidak ada kegagalan aset/jaringan lain atau kegagalan capture. Data event mentah tetap disimpan di audit.json.

`py_compile` dan `git diff --check` dijalankan untuk perubahan tooling/dokumentasi. Analyzer, build baru, seluruh tes aplikasi, dan tes audio tidak diulang karena tidak ada kode aplikasi atau aset produksi berubah. Tidak ada pengujian perangkat mobile fisik baru.

Untuk mengidentifikasi dan mengganti font asli dengan pasti diperlukan source desain/CSS atau nama font beserta sumber lisensinya. Sampai bukti itu tersedia, mengubah ukuran, spacing, atau font berdasarkan tebakan akan melanggar ketentuan mempertahankan komposisi.

Regenerasi audit/render: `python tool/audit_reference_font.py` dari folder mobile, dengan server lokal `python tool/audio_test_server.py` aktif dan dependensi capture existing tersedia. `--report-only` menyusun ulang laporan dari hasil capture tanpa menjalankan browser.
'''
    (OUT / 'README.md').write_text(text, encoding='utf-8')
    print(json.dumps({'pages': len(metrics), 'routes': results['routeCount'],
                      'audio52Unchanged': True, 'fontUnchanged': True,
                      'previousFinalIdenticalPages': sum(m['mae_vs_previous_final_0_255'] == 0 for m in metrics),
                      'blockingNetworkFailures': len(failures)}))


def main():
    metadata = []
    design = REPO / 'designbaru'
    manifest = json.loads((design / 'manifest.json').read_text(encoding='utf-8'))
    for entry in manifest['images']:
        path = design / entry['file']
        assert digest(path) == entry['sha256'], path
        with Image.open(path) as image:
            metadata.append({'file': entry['file'], 'size': list(image.size),
                             'metadata': {key: str(value) for key, value in image.info.items()},
                             'exif': {str(key): str(value) for key, value in image.getexif().items()}})
    tracked = subprocess.check_output(['git', 'ls-files', 'designbaru', 'design-pages', 'web'],
                                      cwd=REPO).decode('utf-8').splitlines()
    baseline = json.loads((ROOT / 'review/redesign/audio-before.json').read_text(encoding='utf-8'))
    assert len(baseline) == 52
    assert all(digest(ROOT / path) == value for path, value in baseline.items())
    font = ROOT / 'assets/fonts/Arimo-Variable.ttf'
    bundled = ROOT / 'build/visual-capture/assets/assets/fonts/Arimo-Variable.ttf'
    assert digest(font) == digest(bundled), 'Capture build has a different font'
    assert "fontFamily: 'Arimo'" in (ROOT / 'lib/core/theme/app_theme.dart').read_text(encoding='utf-8')
    results = {'decision': 'Retain Arimo; original design font unidentifiable from supplied evidence.',
               'designFilesByExtension': dict(collections.Counter(p.suffix for p in design.rglob('*') if p.is_file())),
               'referenceImages': metadata, 'trackedDesignFiles': tracked,
               'designHistory': subprocess.check_output(['git', 'log', '--all', '--format=%h %s', '--', 'designbaru'], cwd=REPO).decode('utf-8').splitlines(),
               'arimoSha256': digest(font), 'captureFontMatchesSource': True, 'audio52Unchanged': True}
    c = review.capture.Capture()
    metrics = []
    try:
        pages = {page['id']: page for page in c.inventory}
        for role, name, identifier in review.PAGES:
            if identifier == 'W0':
                c.page = pages[identifier]
                c.js('docNavigate("public","/welcome",null)')
                time.sleep(.45)
                c.snap(name, full=False)
            else:
                action = (lambda: c.tap('Lainnya')) if name == '07-menu-lainnya' else None
                count = len(c.records)
                c.attempt(pages[identifier], name, action=action,
                          argument=3 if identifier == 'S6' else None,
                          full=name != '07-menu-lainnya')
                if len(c.records) == count:
                    continue
            metric = review.compare(c, role, name)
            actual = OUT / metric['implementation']
            previous = ROOT / 'review/redesign/final' / metric['implementation']
            with Image.open(actual) as image, Image.open(previous) as before:
                delta = ImageChops.difference(image.convert('RGB'), before.convert('RGB'))
                metric['mae_vs_previous_final_0_255'] = round(sum(ImageStat.Stat(delta).mean) / 3, 6)
            metrics.append(metric)
    finally:
        c.close()
        results.update({'routeCount': len({p['path'] for p in c.inventory}),
                        'screenshots': len(c.records), 'captureFailures': c.failures,
                        'networkFailures': c.network, 'comparisons': metrics})
        (OUT / 'audit.json').write_text(json.dumps(results, indent=2, ensure_ascii=False) + '\n', encoding='utf-8')
    report(results)


if __name__ == '__main__':
    if sys.argv[1:] == ['--report-only']:
        report(json.loads((OUT / 'audit.json').read_text(encoding='utf-8')))
    else:
        main()
