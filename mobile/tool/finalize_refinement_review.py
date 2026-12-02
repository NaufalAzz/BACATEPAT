"""Assemble the measured refinement review from actual Flutter captures."""
import hashlib
import json
import math
import re
from pathlib import Path
from zipfile import ZipFile

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[1]
BASE = ROOT / 'review/redesign'
OUT = BASE / 'final'


def load(path):
    return json.loads(path.read_text(encoding='utf-8'))


def log(name):
    data = (OUT / name).read_bytes()
    return data.decode('utf-16' if data.startswith(b'\xff\xfe') else 'utf-8', errors='replace')


def contact_sheet(entries, destination, columns, cell):
    sheet = Image.new('RGB', (columns * cell[0], math.ceil(len(entries) / columns) * cell[1]), '#eeeeee')
    draw = ImageDraw.Draw(sheet)
    for i, (label, path) in enumerate(entries):
        x, y = (i % columns) * cell[0], (i // columns) * cell[1]
        with Image.open(path) as source:
            image = source.convert('RGB')
            image.thumbnail((cell[0], cell[1] - 24), Image.Resampling.LANCZOS)
            sheet.paste(image, (x, y + 24))
        draw.text((x + 4, y + 5), label, fill='#173b40')
    sheet.save(destination)


def main():
    metrics = load(OUT / 'comparison/metrics.json')
    before = {m['name']: m for m in load(OUT / 'metrics-before.json')}
    manifest = load(OUT / 'implementation/manifest.json')
    assert len(metrics) == 17 and len(manifest['screenshots']) == 32
    assert not manifest['failures'] and not manifest['networkFailures']
    assert len({s['path'] for s in manifest['screenshots']}) == 31
    assert 'No issues found' in log('analyze.log')
    assert '+105: All tests passed!' in log('tests.log')
    assert '+15: All tests passed!' in log('ui-final-tests.log')
    assert '+3: All tests passed!' in log('progress-final-tests.log')
    for name in ['build-web.log', 'build-capture.log', 'build-android.log']:
        assert 'Built build' in log(name), name

    audio_ui = load(OUT / 'audio-ui-test.json')
    assert len(audio_ui['passed']) == 8 and audio_ui['maxActive'] == 1 and not audio_ui['errors']
    initial = load(BASE / 'audio-before.json')
    hashes = {name: hashlib.sha256((ROOT / name).read_bytes()).hexdigest() for name in initial}
    web = {name: hashlib.sha256((ROOT / 'build/web/assets' / name).read_bytes()).hexdigest() for name in initial}
    with ZipFile(ROOT / 'build/app/outputs/flutter-apk/app-debug.apk') as apk:
        android = {name: hashlib.sha256(apk.read('assets/flutter_assets/' + name)).hexdigest() for name in initial}
    assert len(hashes) == 52 and hashes == initial == web == android
    (OUT / 'audio-verification.json').write_text(json.dumps({'count': 52, 'sourceWebApkIdentical': True, 'changed': [], 'hashes': hashes}, indent=2), encoding='utf-8')

    for shot in manifest['screenshots']:
        path = OUT / 'implementation' / shot['file']
        assert hashlib.sha256(path.read_bytes()).hexdigest() == shot['sha256'], path
    comparisons = [(m['role'] + '/' + m['name'], OUT / 'comparison' / m['role'] / (m['name'] + '-side-by-side.png')) for m in metrics]
    contact_sheet(comparisons, OUT / 'contact-sheet-reference.png', 3, (520, 600))
    pages = []
    for shot in manifest['screenshots']:
        path = OUT / 'implementation' / shot['file']
        viewport = path.with_name(path.stem + '-viewport.png')
        if shot['fullPage'] and viewport.exists():
            path = viewport
        pages.append((shot['id'] + ' ' + shot['path'], path))
    contact_sheet(pages, OUT / 'contact-sheet-all-pages.png', 6, (260, 600))

    notes = {
        '01-pembuka': ('Ilustrasi buku/ring dan logo asli 2x; ukuran judul, sentence case, CTA beralas solid, palet.', 'Font source tidak tersedia; Arimo dipakai sebagai padanan metrik Arial.'),
        '01-login-guru': ('Logo asli; kepadatan standar; heading 36, label 16, field/tombol dan jarak vertikal.', 'Font asli tidak disertakan; kontrol simulasi lama dipertahankan di bawah halaman.'),
        '02-ringkasan': ('Logo/ikon asli, palet presisi, metrik font, ukuran kontrol, notice dan panel bersama.', 'Data skor/aktivitas berbeda dari ilustrasi; ringkasan existing mencakup semua kelas.'),
        '03-data-siswa': ('Tab bergaris; kotak pencarian/tombol setinggi referensi; baris persegi, avatar dan badge.', 'Status sebenarnya mengikuti riwayat; contoh Maju tidak direkayasa.'),
        '04-data-kelas': ('Kanvas transparan, pemisah baris, bentuk blok kelas, ukuran tombol dan heading.', 'Nilai rata-rata berasal dari riwayat aktual; kontrol CRUD tetap tersedia.'),
        '05-bank-materi': ('Baris tabel persegi tanpa jarak antarkartu, skala glyph/teks dan logo asli.', 'Kategori suku kata serta urutan/judul materi existing dipertahankan.'),
        '06-evaluasi-rekaman': ('Hierarki rubric, padding panel, consent dipindahkan ke bagian existing, header dan tipografi.', 'Rekaman Guru masih simulasi existing; field ketepatan/kelancaran/saran wajib tetap ada.'),
        '07-menu-lainnya': ('Lima baris sesuai referensi, divider/tinggi baris, avatar membuka profil existing.', 'Font asli tidak disertakan; ikon menu memakai potongan artwork asli 2x.'),
        '08-profil-guru': ('Metrik nama/label, toggle tanpa outline tebal, panel, logo/ikon navigasi asli.', 'Retensi 90-180 hari dan identitas akun mengikuti aturan/data existing.'),
        '09-formulir': ('Nama dan kelas ditampilkan terlebih dahulu; palet/font/field/header dikoreksi; field wajib tetap dirender.', 'Username, kata sandi, wali dan dua persetujuan wajib membuat formulir lebih tinggi.'),
        '01-login-siswa': ('Logo asli, font/label/field berukuran referensi; kepadatan standar dan alas tombol.', 'Font asli tidak disertakan; kontrol simulasi tetap tersedia di bawah.'),
        '02-beranda': ('Avatar dan logo asli; skala greeting/hero/teks/kartu, navigasi asli dan palet.', 'Data judul, durasi dan hasil belajar mengikuti data aktual; tidak diisi angka desain.'),
        '03-daftar-latihan': ('Hero dua area sesuai referensi, filter persegi, glyph dan kartu lebih besar.', 'Deskripsi tetap terbaca; kategori/urutan materi existing dipertahankan.'),
        '04-kenali-huruf': ('Glyph memakai metrik Arial-compatible, apel asli 2x, ukuran stage/teks/spacing dan palet.', 'Font asli tidak tersedia. MP3, controller, fingerprint dan single playback tetap identik.'),
        '05-pengerjaan-latihan': ('Tipografi, kepadatan tombol, logo fokus dan palet diperbaiki.', 'Bank soal existing berisi tiga pilihan dan stimulus wajib; desain berisi empat pilihan tanpa gambar.'),
        '06-kemajuan': ('Palet banner, font/panel/toggle/navigasi; filter dipindahkan ke bagian yang dapat dibuka.', 'Data demo belum memiliki baseline/durasi desain; skor tidak diubah menjadi waktu belajar.'),
        '07-profil': ('Metrik profil, switch, label dan panel; logo/ikon navigasi asli.', 'Informasi akun/pengaturan tambahan tetap dapat dibuka.'),
    }
    records = []
    for m in metrics:
        old = before[m['name']]
        records.append({'page': m['name'], 'role': m['role'], 'route': m['route'], 'maeBefore': old['mae_0_255'], 'maeAfter': m['mae_0_255'], 'deltaMae': round(m['mae_0_255']-old['mae_0_255'],3), 'pixelsBefore': old['pixels_difference_gt16_percent'], 'pixelsAfter': m['pixels_difference_gt16_percent'], 'corrections': notes[m['name']][0], 'remaining': notes[m['name']][1]})
        target = OUT / 'before-after' / m['role']
        target.mkdir(parents=True, exist_ok=True)
        with Image.open(BASE / old['implementation']) as previous, Image.open(OUT / m['implementation']) as current:
            triptych = Image.new('RGB', (2340, 1720), 'white')
            with Image.open(OUT / m['reference']) as reference:
                triptych.paste(reference.convert('RGB'), (0,32))
            triptych.paste(previous.convert('RGB'), (780,32))
            triptych.paste(current.convert('RGB'), (1560,32))
            d=ImageDraw.Draw(triptych)
            for x,text in [(8,'REFERENCE'),(788,'BEFORE REFINEMENT'),(1568,'AFTER REFINEMENT')]: d.text((x,8),text,fill='black')
            triptych.save(target / (m['name'] + '.png'))
    (OUT / 'before-after.json').write_text(json.dumps(records,indent=2),encoding='utf-8')
    improved = sum(r['maeAfter'] < r['maeBefore'] for r in records)
    lines = ['# BACATEPAT - refinement visual', '',
        'Referensi: 17 PNG viewport asli `designbaru`, Chrome 390 x 844 logical pixels, DPR 2. Semua bukti berasal dari widget Flutter aktual, bukan gambar halaman sebagai UI.', '',
        '## Perubahan nyata', '',
        '- Audit individual meliputi seluruh 17 referensi; palet hasil pengukuran tersedia pada `reference-audit.json`.',
        '- Logo/wordmark, ilustrasi buku, avatar, apel, sembilan ikon navigasi, lima ikon menu, ikon akun/arrow dan waveform diekstrak dari PNG 2x asli. Label, field, kontrol, huruf dinamis dan layout tetap widget.',
        '- Kepadatan kontrol ditetapkan standard agar rendering web mobile tidak menyusut mengikuti platform desktop. Ukuran field/CTA, judul, tab kelas, baris tabel, toggle, dan komposisi hero dikoreksi.',
        '- Font Nunito/Andika pada area referensi diganti Arimo setelah perbandingan metrik glyph lokal. Arimo kompatibel metrik Arial; font asli tidak dapat diidentifikasi secara pasti dari PNG. Tidak ada klaim bahwa Arimo adalah font source desain.',
        '- UTF-8 label dan separator diperiksa; tidak ada perubahan audio, backend, database atau rute.', '',
        '## Bukti sebelum dan sesudah', '',
        f'{improved}/17 halaman memiliki MAE lebih rendah dibanding hasil redesign sebelumnya. Angka ini bukan skor kesamaan. Perbedaan data/statistik/field wajib juga dihitung oleh diff; penurunan MAE tidak membuktikan pixel-perfect.', '',
        '[Contact sheet seluruh halaman](contact-sheet-all-pages.png) - [Contact sheet 17 perbandingan](contact-sheet-reference.png)', '',
        '| Halaman | Koreksi | MAE sebelum / sesudah | Bukti | Selisih yang masih ada |', '|---|---|---:|---|---|']
    for r in records:
        role,name=r['role'],r['page']
        links=f'[sebelum/sesudah](before-after/{role}/{name}.png) / [sejajar](comparison/{role}/{name}-side-by-side.png) / [overlay](comparison/{role}/{name}-overlay.png) / [diff](diff/{role}/{name}.png)'
        lines.append(f"| {role}/{name} | {r['corrections']} | {r['maeBefore']:.3f} / {r['maeAfter']:.3f} | {links} | {r['remaining']} |")
    lines += ['', '## Seluruh route', '', '| Role | Route | Screenshot full-page aktual |', '|---|---|---|']
    for s in manifest['screenshots']:
        lines.append(f"| {s['role']} | `{s['path']}` | [{s['title']}](implementation/{s['file']}) |")
    lines += ['', '## Verifikasi', '',
        '- Analyzer: bersih. Automated tests: **105 lulus**, dilanjutkan **15 tes UI ulang dan 3 tes kemajuan** setelah penyesuaian akhir. Cakupan termasuk seluruh route 320/390/1280, text scaling, keyboard, reduced motion, filter/replay/cleanup, auth demo dan alur latihan.',
        '- Build web utama, target screenshot release, dan APK debug berhasil. Log tersedia di folder ini.',
        '- 52 SHA-256 MP3 identik pada source, bundle web, dan APK: `audio-verification.json`.',
        '- Capture seluruh 31 route: 32 halaman/state, nol error render/network; screenshot panjang merupakan scroll aktual dengan header/footer sekali.',
        '- Pengujian playback aktual tercatat pada `audio-ui-test.json`; bukan validasi naturalitas suara baru.',
        '- Tidak ada perangkat fisik yang tersedia. Build iOS dan pengujian Android/iOS fisik tidak dijalankan.', '',
        '## Kendala spesifik', '',
        'Folder `designbaru` hanya berisi 48 PNG, README dan manifest. `design-pages` juga berisi PNG; source Figma/HTML/CSS/SVG/font tidak ditemukan. Ikon navigasi dan artwork terisolasi dapat dipakai dari raster asli, tetapi source font dan vector aslinya tidak tersedia. Arimo memiliki [lisensi OFL](https://github.com/googlefonts/Arimo); salinan lisensi disertakan pada `assets/fonts/Arimo-OFL.txt`.', '',
        'State navigasi, role, tab awal, viewport dan huruf A sama. Isi data 13 halaman dinamis berbeda dari ilustrasi desain: skor, histori, kelas, status, jumlah pilihan soal dan retensi mengikuti aplikasi. Tidak ada data ilustratif yang disisipkan ke produksi. Empat halaman statis dapat dibandingkan tanpa perbedaan data. Field wajib dan kontrol existing tetap tersedia.', '',
        'Teks sekunder memakai `#566D72` dan label kecil pada hero memakai warna lebih terang untuk mempertahankan kontras pengujian. Warna utama/kanvas/panel memakai sampling PNG. Header panjang dapat mengecilkan wordmark/label secara proporsional agar teks lengkap tetap terbaca tanpa overflow.', '',
        'Hasil tidak dinyatakan pixel-perfect. Tabel mencatat selisih aktual; source font/vector dan data referensi yang tidak tersedia tidak diganti dengan klaim kesamaan.', '',
        '## File terkait', '',
        '- Tema dan komponen: `lib/core/theme/app_theme.dart`, `app_tokens.dart`, `lib/core/components/reference_*.dart`, dan `baca_tepat_mark.dart`.',
        '- Pembuka/login: `lib/app/role_selection_page.dart`, `lib/features/auth/login_page.dart`.',
        '- Siswa: `student_shell.dart`, `dashboard/student_dashboard_page.dart`, `practice/student_practice_pages.dart`, `progress/student_progress_page.dart`, `alphabet/alphabet_page.dart`, dan `alphabet_widgets.dart`.',
        '- Guru: `teacher_shell.dart`, `teacher_widgets.dart`, `dashboard/dashboard_page.dart`, `classes/classes_page.dart`, `students/students_pages.dart`, `materials/materials_pages.dart`, dan `audio_review/audio_review_page.dart`.',
        '- Aset: `assets/images/reference/` (25 ekstraksi sumber), `assets/fonts/Arimo-Variable.ttf`, `Arimo-OFL.txt`, `pubspec.yaml`, launcher/splash web/Android/iOS.',
        '- Automation: `tool/extract_reference_assets.py`, `export_reference_brand.py`, `capture_redesign.py`, `check_redesign_audio_ui.py`, dan `finalize_refinement_review.py`.',
        '- Tes UI diperbarui untuk font referensi dan lokasi filter baru tanpa menghapus asersi skor/data: `test/alphabet_test.dart`, `adaptive_learning_pages_test.dart`, dan `widget_test.dart`.', '',
        'Jalankan dari `mobile/`: `flutter run -d chrome`. Reproduksi capture: build `tool/screenshot_app.dart`, jalankan server lokal existing port 8767, lalu `BACATEPAT_REVIEW_DIR=review/redesign/final` dan `python tool/capture_redesign.py`.', '']
    (OUT/'REPORT.md').write_text('\n'.join(lines),encoding='utf-8')
    missing=[link for link in re.findall(r'\]\(([^)]+)\)', '\n'.join(lines)) if not link.startswith('https:') and not (OUT/link).exists()]
    assert not missing, missing
    print(json.dumps({'routes':31,'screenshots':32,'comparisons':17,'maeImprovedPages':improved,'audioIdentical':52},indent=2))


if __name__ == '__main__':
    main()
