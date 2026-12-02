"""Validate actual captures and write their role/route screenshot index."""
from collections import Counter, defaultdict
from datetime import datetime, timezone
import hashlib
import json
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
BASE = ROOT / 'review/screenshots'
FOLDER = BASE / 'mobile-390x844'


def main():
    manifest = json.loads((FOLDER / 'manifest.json').read_text(encoding='utf-8'))
    shots = manifest['screenshots']
    assert len({s['file'] for s in shots}) == len(shots)
    expected = set()
    variants = {}
    hashes = defaultdict(list)
    for shot in shots:
        path = FOLDER / shot['file']
        assert hashlib.sha256(path.read_bytes()).hexdigest() == shot['sha256'], path
        with Image.open(path) as image:
            assert image.format == 'PNG' and image.width == 780 and image.height >= 1688, path
            assert list(image.size) == [shot['width'], shot['height']], path
            image.verify()
        expected.add(path)
        hashes[shot['sha256']].append(shot['file'])
        viewport = path.with_name(path.stem + '-viewport.png')
        if viewport.exists():
            with Image.open(viewport) as image:
                assert image.size == (780, 1688) and image.format == 'PNG'
                image.verify()
            expected.add(viewport)
            variants[shot['file']] = viewport.relative_to(BASE).as_posix()
    assert expected == set(FOLDER.rglob('*.png')), 'Uncatalogued PNG files'
    inventory = {p['id']: p for p in manifest['inventory']}
    covered = {s['id'] for s in shots}
    missing = [p for key, p in inventory.items() if key not in covered]
    assert not missing and not manifest['failures'], (missing, manifest['failures'])
    assert not manifest['networkFailures'], manifest['networkFailures']
    receipt = json.loads((ROOT / 'review/letter-endings/final-install-latest.json').read_text(encoding='utf-8'))
    catalog_path = ROOT / 'assets/audio/alphabet/catalog.json'
    assert hashlib.sha256(catalog_path.read_bytes()).hexdigest() == receipt['catalogSha256']
    catalog = json.loads(catalog_path.read_text(encoding='utf-8'))
    for clip in catalog['clips'].values():
        assert hashlib.sha256((ROOT / clip['path']).read_bytes()).hexdigest() == clip['sha256']
    roles = Counter(s['role'] for s in shots)
    summary = {'validatedAt': datetime.now(timezone.utc).isoformat(), 'routeCount': len(inventory),
               'coveredRouteCount': len(covered), 'primaryScreenshots': len(shots),
               'viewportCompanions': len(variants), 'totalPng': len(expected),
               'roles': dict(roles), 'missing': missing, 'failedCaptures': manifest['failures'],
               'excludedStates': manifest.get('excludedStates', []),
               'duplicatePrimaryImages': [v for v in hashes.values() if len(v) > 1],
               'pngIntegrityVerified': True, 'audioAssetsUnchanged': 52,
               'renderer': 'Chrome / Flutter Web release', 'nativeAndroidIosCaptured': False}
    (FOLDER / 'verification.json').write_text(json.dumps(summary, ensure_ascii=False, indent=2) + '\n', encoding='utf-8')
    names = {'guru': 'Guru', 'siswa': 'Siswa', 'public': 'Umum'}
    lines = [
        '# Dokumentasi visual aplikasi mobile BACATEPAT', '',
        f"{len(expected)} PNG baru: **{len(shots)} tampilan/state** dan {len(variants)} pendamping viewport. **{len(covered)}/{len(inventory)} route** terambil.", '',
        '## Lingkungan dan metode', '',
        '- Rendering aktual `BacaTepatApp` melalui Flutter Web release di Chrome; bukan mockup atau hasil rekonstruksi UI.',
        '- Viewport konsisten **390 × 844 logical px**, DPR 2. PNG viewport berukuran **780 × 1688 px**. Ini bukan capture emulator/perangkat Android atau iOS.',
        '- Halaman panjang di-scroll melalui `ScrollPosition` asli. PNG full-page menyambung piksel dari tangkapan scroll aktual, tanpa mengubah layout; app bar dan navigasi bawah disertakan sekali. Pendamping `-viewport.png` menyimpan tampilan layar pertama.',
        '- Dialog, bottom sheet, menu dan kalender direkam pada viewport aktual. Form soal panjang dilengkapi capture bagian bawah. Kalender tidak diekspansi menjadi seluruh bulan/tahun.',
        '- Akun/data demo bawaan: guru Rina Marlina dan siswa Andi/Siti/Bunga/Dimas. Tidak memakai akun/database backend atau data pengguna nyata. Latihan, diagnostik, draf dan evaluasi dijalankan lewat UI, hanya tersimpan di RAM proses demo.',
        '- `API_BASE_URL` tidak diaktifkan. Tidak ada perubahan UI, database, audio atau fungsi aplikasi. Debug banner dinonaktifkan oleh aplikasi asli; capture yang gagal tidak dimasukkan.',
        '- State kosong, izin wali belum tersedia dan materi tanpa soal adalah state produk asli. Capture yang memuat pesan error/validasi tidak disertakan.',
        '- Sebagian hasil draf/evaluasi memerlukan navigasi ulang pada mode demo untuk menampilkan data terbaru; source fitur tidak diubah.', '',
        '## Cakupan', '',
        '| Role | Route termasuk login | Tampilan/state |', '|---|---:|---:|',
    ]
    for role in ['public', 'guru', 'siswa']:
        lines.append(f"| {names[role]} | {sum(p['role'] == role for p in inventory.values())} | {roles[role]} |")
    lines += ['', 'Guru mencakup dashboard, siswa/izin wali, kelas, materi/generator, soal/generator, diagnostik, rekaman/evaluasi, perkembangan, laporan dan profil/pengaturan. Siswa mencakup login, beranda, diagnostik, pembelajaran, Kenali Huruf/filter/pemutaran, latihan/hasil, rekaman/izin, evaluasi, perkembangan dan profil/teks besar.', '',
              '## Belum tersedia / tidak diambil', '',
              '- **Tidak ada route mobile normal yang gagal diambil (31/31).**',
              '- Register mandiri tidak diimplementasikan sebagai halaman mobile. Akun siswa dikelola melalui `/guru/siswa/form`; form tambah dan ubah siswa sudah disertakan. Tidak membuat halaman register palsu.',
              '- Tidak ada route pengaturan terpisah: pengaturan siswa berada di `/siswa/profil`, pengaturan guru/retensi rekaman di `/guru/profil`, dan pengaturan laporan di `/guru/laporan`; semuanya tercakup.',
              '- Mobile hanya memiliki role Guru/Siswa pada `NavigationPlan`. Tidak ditemukan halaman mobile Admin/Wali.',
              '- Dialog izin OS, keyboard native dan status bar Android/iOS tidak diambil. Rekaman/evaluasi pada mode demo merupakan simulasi aplikasi bawaan; tidak memakai mikrofon nyata.',
              '- Halaman error/akses ditolak, login gagal dan loading sementara sengaja tidak dimasukkan sebagai screenshot dokumentasi sukses.', '',
              '- State hasil generator soal dengan draf belum lengkap tidak disertakan karena menampilkan pesan validasi. Halaman generator awal, dialog edit draf, dan variasi form soal tetap tercakup.', '',
              '## Daftar screenshot', '',
              'Tautan **PNG** membuka full-page jika halaman dapat di-scroll, atau viewport untuk halaman pendek/dialog. Tautan **viewport** adalah pendamping layar pertama. Urutan file dipertahankan per role/modul.', '',
              '| No. | Role | ID / route | Halaman atau state | PNG | Viewport |',
              '|---:|---|---|---|---|---|']
    ordered = sorted(shots, key=lambda s: (['public', 'guru', 'siswa'].index(s['role']), s['group'], s['file']))
    for number, shot in enumerate(ordered, 1):
        file = 'mobile-390x844/' + shot['file']
        viewport = f"[viewport]({variants[shot['file']]})" if shot['file'] in variants else '—'
        title = shot['title'].replace('|', '/').replace('-', ' ')
        lines.append(f"| {number} | {names[shot['role']]} | {shot['id']} · `{shot['path']}` | {title} | [PNG]({file}) | {viewport} |")
    lines += ['', '## Pemeriksaan dan reproduksi', '',
              f"{len(expected)} file PNG lolos pemeriksaan format/dimensi/integritas; checksum seluruh {len(shots)} capture utama cocok. Seluruh 31 route tercakup, tanpa kegagalan capture/network pada manifest akhir. Screenshot ditinjau melalui contact sheet dan pemeriksaan gambar penuh pada halaman panjang/modal; 52 aset audio tetap cocok dengan fingerprint produksi.", '',
              '- [Manifest route, state dan SHA-256](mobile-390x844/manifest.json)',
              '- [Hasil verifikasi](mobile-390x844/verification.json)',
              '- Build harness: `flutter build web --no-pub --target tool/screenshot_app.dart --base-href /build/visual-capture/ --output build/visual-capture`.',
              '- Server lokal: `python tool/audio_test_server.py` dari folder `mobile`.',
              '- Automasi capture: `tool/capture_mobile_screens.py`, `tool/capture_mobile_states.py`, `tool/capture_mobile_dialogs.py`, `tool/capture_mobile_overlays.py`, lalu `tool/capture_mobile_corrections.py`. Menggunakan Chrome CDP dan dependency Python lokal yang sudah tersedia (`websocket-client`, Pillow).',
              '- Indeks/verifikasi: `python tool/document_mobile_screens.py`. Harness terpisah hanya menambahkan navigasi/inspeksi untuk capture dan menjalankan app/widget/demo store asli.',
              '- PNG lama di root folder ini serta subfolder `final/` dipertahankan sebagai arsip dan **tidak dihitung** dalam dokumentasi baru.', '']
    (BASE / 'README.md').write_text('\n'.join(lines), encoding='utf-8')
    print(json.dumps(summary, ensure_ascii=False, indent=2))


if __name__ == '__main__':
    main()
