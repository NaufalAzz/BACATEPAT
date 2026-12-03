"""Assemble QA reports from recorded evidence, keeping skips explicit."""
import collections
import hashlib
import json
from pathlib import Path
import re
import statistics
import subprocess
from zipfile import ZipFile

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / 'review/final-qa'


def read(name):
    raw = (OUT / name).read_bytes()
    return raw.decode('utf-16' if raw.startswith((b'\xff\xfe', b'\xfe\xff')) else 'utf-8-sig')


def load(name):
    return json.loads(read(name))


def write(name, text):
    (OUT / name).write_text(text.strip() + '\n', encoding='utf-8')


def main():
    web = load('web-e2e-results.json')
    api = load('api-http-results.json')
    responsive = load('responsive-results.json')
    accessibility = load('accessibility-results.json')
    forms = load('forms-e2e-results.json')
    edge = load('audio-edge-playback.json')
    assert len(edge['clips']) == 52 and not edge['errors']
    assert all(clip['started'] and clip['ended'] and clip['progressed'] for clip in edge['clips'])
    assert web['status'] == api['status'] == 'PASS'
    assert len(web['clips']) == 52 and len(web['routes']) == 31
    assert len(responsive) == 248 and all(row['pass'] for row in responsive)
    assert len(accessibility) == 12 and all(row['pass'] for row in accessibility)
    assert 'No issues found' in read('analyze-final.log')
    count = int(re.search(r'\+(\d+): All tests passed!', read('tests-final.log')).group(1))
    targeted = int(re.search(r'\+(\d+): All tests passed!', read('visual-protection-regression.log')).group(1))
    assert 'Built build' in read('build-web.log') and 'Built build' in read('build-apk.log')
    for filename, expected in [('api-ownership-final.log', 'authorization passed'),
                               ('api-retention-final.log', 'retention passed'),
                               ('api-ai-worker-final.log', 'consent checks passed'),
                               ('api-probe.log', 'recovery passed')]:
        assert expected in read(filename), filename
    hashes = load('audio-sha256.json')['hashes']
    sha = lambda data: hashlib.sha256(data).hexdigest()
    with ZipFile(ROOT / 'build/app/outputs/flutter-apk/app-debug.apk') as apk:
        assert all(sha((ROOT / path).read_bytes()) == sha((ROOT / 'build/web/assets' / path).read_bytes())
                   == sha(apk.read('assets/flutter_assets/' + path)) == expected for path, expected in hashes.items())
    protected = ['mobile/assets/audio', 'mobile/assets/fonts', 'mobile/assets/images',
                 'mobile/lib/core/theme', 'mobile/lib/app/navigation_plan.dart', 'api/database', 'database']
    changed = subprocess.check_output(['git', 'diff', '--name-only', '--', *protected], cwd=ROOT.parent).decode().splitlines()
    assert not changed, changed
    (OUT / 'protection-results.json').write_text(json.dumps({'audioCount': 52,
        'sourceWebApkSha256Identical': True, 'protectedTrackedFilesChanged': changed,
        'routeCount': 31, 'uiScope': 'Bugfix only; see BUG-REPORT.md'}, indent=2), encoding='utf-8')
    gates = [
        ('Analyzer', 'PASS'), ('Flutter automated suite', 'PASS'),
        ('248 responsive renders', 'PASS'), ('12 sampled semantics guidelines', 'PASS'),
        ('Live API diagnostic/practice/evaluation flow', 'PASS'), ('Cross-class ownership', 'PASS'),
        ('Recording retention', 'PASS'), ('AI worker mocked', 'PASS'), ('Missing FFprobe recovery', 'PASS'),
        ('31 Chrome route renders', 'PASS'), ('52 Chrome local MP3 playbacks', 'PASS'),
        ('52 Edge local MP3 media probe', 'PASS'),
        ('Chrome interaction/error recovery', 'PASS'), ('Live teacher empty form validation', 'PASS'),
        ('Web release build', 'PASS'), ('APK debug build', 'PASS'), ('Protected audio/fonts/tokens/routes', 'PASS'),
        ('UI student save persists to API', 'FAIL'),
        ('API diagnostic available in Flutter', 'FAIL' if forms.get('diagnosticUiEmpty') else 'SKIP'),
        ('Native device execution', 'SKIP'), ('iOS build/device', 'SKIP'), ('TalkBack/VoiceOver/NVDA', 'SKIP'),
        ('All buttons and every modal permutation', 'SKIP'), ('Native microphone end-to-end', 'SKIP'),
        ('Sustained memory/jank/load soak', 'SKIP'), ('Full WCAG conformance', 'SKIP'),
    ]
    totals = collections.Counter(status for _, status in gates)
    (OUT / 'gate-results.json').write_text(json.dumps({'totals': dict(totals), 'gates': gates}, indent=2), encoding='utf-8')
    intro = f'''# Final Functional & Usability QA — BACATEPAT

Tanggal: 3 Desember 2026, Asia/Jakarta. **Belum siap rilis operasional penuh.** Redesign dan audio terlindungi, tetapi sebagian alur UI masih menggunakan store lokal/simulasi meskipun API backend berfungsi. Tidak ada klaim semua fitur terintegrasi atau kepatuhan aksesibilitas penuh.

Gate audit: **{totals['PASS']} PASS / {totals['FAIL']} FAIL / {totals['SKIP']} SKIP**. Gate adalah kelompok pemeriksaan, bukan penjumlahan unit test, request, dan render yang saling tumpang tindih. [Definisi dan hasil tiap gate](gate-results.json).

- Flutter: **{count} tes lulus**, analyzer bersih; baseline sebelumnya 105 lulus. Penyesuaian akhir agar flex hanya berubah pada teks besar diverifikasi ulang lewat **{targeted} tes UI terkait** (overlap, tidak dijumlahkan sebagai tes unik). Tujuh overflow pada skala teks 200% diperbaiki; **248/248** render matriks final lulus.
- Chrome: **31/31** route dirender, **52/52** klip lokal benar-benar diputar hingga selesai. Replay, seleksi cepat, cleanup, filter, login API, offline, timeout 15 detik, HTTP500 yang diinjeksi, dan recovery diuji. Edge juga memutar **52/52** file melalui probe media existing; bukan E2E seluruh UI Edge. Naturalitas suara tidak dinilai ulang.
- API: **{len(api['requests'])} request** pada alur existing beserta input negatif; ekspektasi positif/negatif lulus. Tiga suite backend existing dan regresi FFprobe juga lulus. Respons 401/403/422 yang memang diharapkan bukan kegagalan tes.
- Build web release dan APK debug berhasil. APK bukan bukti eksekusi perangkat; lihat devices.log. Tidak ada Android/iOS fisik yang diuji.
- **52 SHA-256 Sofia identik** pada source, web bundle, dan APK. Arimo, logo/ilustrasi, token desain, inventaris 31 route, schema, dan database pengguna tidak diubah. Backend hanya menerima perbaikan error FFprobe; tidak ada migrasi baru.

Database uji: MySQL khusus localhost:3308, `bacatepat_qa_20261203`, direktori `.dart_tool/final-qa-mysql`; API uji localhost:8008. Fixture sintetis; tidak ada API AI berbayar dipanggil. Script AI memakai fake HTTP. Tidak ada operasi destruktif pada database pengguna.

Perbaikan: jawaban diagnostik terkunci setelah feedback, label hasil latihan mengikuti skor, hitungan jawaban server dipertahankan, laporan tidak mengasumsikan ID 1, layout menyesuaikan teks 200%, dan FFprobe hilang mengembalikan 503 alih-alih menyalahkan audio pengguna dengan 422.

Penghambat rilis: penyimpanan administrasi UI belum menulis API; diagnostik API belum tersambung ke UI; perekaman/evaluasi UI masih simulasi. Kebutuhan ini bukan regresi visual, tetapi tidak boleh dipasarkan sebagai alur produksi lengkap. Perbaikannya memerlukan penyambungan fitur lintas-modul dan perekaman native, bukan penyesuaian kosmetik QA.

Laporan: [Test results](TEST-RESULTS.md), [Usability](USABILITY-AUDIT.md), [Accessibility](ACCESSIBILITY-AUDIT.md), [Bug report](BUG-REPORT.md), [Regression](REGRESSION-RESULTS.md).
'''
    write('SUMMARY.md', intro)
    route_rows = '\n'.join(f"| {r['id']} | `{r['path']}` | {r['role']} | PASS render |" for r in web['routes'])
    gate_rows = '\n'.join(f'| {name} | {status} |' for name, status in gates)
    durations = [r['milliseconds'] for r in api['requests']]
    write('TEST-RESULTS.md', f'''# Hasil pengujian aktual

| Gate | Hasil |
| --- | --- |
{gate_rows}

## Bukti dan cakupan

| Lapisan | PASS / FAIL / SKIP | Bukti |
| --- | --- | --- |
| Automated Flutter | {count} / 0 / 0 | [tests-final.log](tests-final.log); unit/store/widget, bukan perangkat fisik |
| UI regression setelah perlindungan komposisi normal | {targeted} / 0 / 0 | [visual-protection-regression.log](visual-protection-regression.log), overlap dengan suite penuh |
| Responsive render | 248 / 0 / 0 | [responsive-results.json](responsive-results.json): 31 route x 8 kondisi |
| Semantics guideline sampel | 12 / 0 / 0 | [accessibility-results.json](accessibility-results.json): 4 viewport awal x label/44pt/48dp |
| Chrome route | 31 / 0 / 0 | [web-e2e-results.json](web-e2e-results.json), session demo untuk inventaris route |
| Audio Chrome | 52 / 0 / 0 | ended event setelah interaksi pada player asli; no autoplay, max satu, cleanup |
| Audio Edge | 52 / 0 / 0 | [audio-edge-playback.json](audio-edge-playback.json): started/progressed/ended pada probe media, bukan seluruh UI |
| HTTP API | suite PASS, {len(api['requests'])} request | [api-http-final.log](api-http-final.log), [transaksi request/status](api-http-results.json) |
| Ownership/retention/AI/probe | 4 / 0 / 0 suite | api-ownership-final.log, api-retention-final.log, api-ai-worker-final.log, api-probe.log |
| Persistensi formulir UI | 0 / 1 / 0 | [forms-e2e-results.json](forms-e2e-results.json), [screenshot](evidence/guru/siswa/h01-student-local-save.png) |

HTTP existing menguji login, role siswa ditolak di endpoint guru, kelas/siswa/materi/soal/tes sintetis, diagnostik idempotent, snapshot, latihan, progres, pendampingan, PDF, consent rekaman, WAV sintetis, evaluasi/revisi konflik409, pemisahan antarsiswa, hasil bertahan setelah login ulang, dan token ditolak setelah logout. Tambahan negatif: input kosong/pendek, username mirip injeksi SQL, role salah, anonim, bearer tidak valid. AI eksternal tidak diakses. Temuan diagnostik menggunakan siswa fixture peer yang belum mengerjakan tes, bukan Andi yang memiliki riwayat selesai.

Chrome login merupakan Flutter -> HTTP -> Laravel -> MySQL aktual. Skenario HTTP500 diinjeksi pada transport Chrome; offline melalui Network.emulateNetworkConditions; timeout melalui latency18s terhadap batas client15s; recovery login dengan latency250ms dan throughput64KB/s. Ini bukan bukti backend benar-benar mengalami gangguan500 atau outage produksi. Satu ERR_INTERNET_DISCONNECTED adalah injeksi yang disengaja. Tidak ada Runtime.exceptionThrown pada sesi yang selesai.

## Inventaris route

PASS pada tabel berikut berarti halaman menghasilkan render tanpa Flutter error pada state demo/argumen fixture, bukan setiap tombol menulis database. API live diuji pada login/profil dan formulir yang dinyatakan di atas. State detail tanpa argumen dapat berupa guard/empty state yang sah.

| ID | Route | Role | Hasil |
| --- | --- | --- | --- |
{route_rows}

## Security dan integritas data

Role/ownership dan logout token diuji HTTP pada database uji; session guard deeplink juga diuji widget. Error login tidak mengembalikan password; LearningDataController secara eksplisit memilih field siswa tanpa password_hash, dan opsi siswa tidak memuat is_correct (assert existing HTTP suite). Flutter memakai flutter_secure_storage; alur login web benar-benar menulis token, tetapi cold-reload restore dan Keystore/Keychain native belum diuji. Sanctum/password hashing dan allowlist CORS ditinjau source; ini bukan penetration test atau pembuktian kriptografi. CORS origin QA berhasil digunakan melalui browser; seluruh origin negatif/status akun nonaktif belum dieksekusi ulang.

Satu string username mirip injeksi ditolak401; tidak menyimpulkan semua endpoint kebal injeksi. Validasi password pendek, role, consent, konflik revisi409, duplikasi completion dan pemisahan antarsiswa diuji. Database schema/seed pengguna tidak diedit; migrasi hanya pada instance QA. Private WAV sintetis dibuat endpoint recording pada storage lokal untuk database QA; tidak ada file rekaman pengguna dihapus. Endpoint deployment HTTPS, konfigurasi production, backup restore, rate-limit load test dan penilaian keamanan dependensi mendalam belum diverifikasi. APK tetap memakai konfigurasi signing debug existing; tidak untuk publikasi store.

## Performance dan reliability

Waktu siap harness awal yang terukur: {web.get('readySeconds', 'tidak tercatat')} detik, termasuk startup Chrome dan wait harness. Navigasi per-route mencakup wait tetap0.85s sehingga bukan benchmark render murni. Median request API lokal {statistics.median(durations):.0f}ms, maksimum {max(durations)}ms; ini bukan SLO produksi. [diagnostic-performance.json](diagnostic-performance.json) mencatat heap sebelum/sesudah20 transisi dan120 interval requestAnimationFrame idle. Sampel mencatat frame>50ms; ini observasi headless pada mesin uji, bukan bukti jank native atau penyebab spesifik. Tidak ditemukan loop request tak terbatas pada sesi terbatas ini. Tidak ada klaim bebas memory leak/frame jank: pengujian soak dan profiling native belum dijalankan.

## Kendala dan cara ulang

Tidak semua permutasi modal, tombol edit/hapus/generator, session race, seluruh UI browser Edge, atau virtual keyboard native diuji. Registry routes dan widget suite tidak membuktikan seluruh state tersebut. Tidak ada register publik pada inventaris; akun siswa dibuat oleh guru.

Dari mobile: `flutter analyze --no-pub`, `flutter test --no-pub --reporter expanded`, `flutter build web --release --no-pub`, `flutter build apk --debug --no-pub`. Gunakan log command yang disimpan untuk wrapper SDK setempat. Harness E2E: target `tool/screenshot_app.dart`, output `build/final-qa-web`, `--base-href=/build/final-qa-web/`, `--dart-define=API_BASE_URL=http://127.0.0.1:8008/api/v1`, server `tool/audio_test_server.py`, lalu `python tool/final_qa_web.py`. Database dan kredensial yang digunakan harus database demo terisolasi, bukan produksi.

Percobaan awal harness salah base-href dan pembacaan strip horizontal diperbaiki; playback tidak diganti. Uji semantics awal memiliki handle teardown pada harness dan diperbaiki sebelum suite final. Alur API awal gagal422 karena FFprobe tidak tersedia, lalu dependencia QA dipasang secara lokal, bug error503 diperbaiki, dan suite diulang. Log awal disimpan sebagai bukti; status final berasal dari log final.
''')
    write('BUG-REPORT.md', '''# Temuan dan status perbaikan

Severity: Critical = kebocoran/kerusakan data langsung; High = alur inti tidak dapat dipakai atau hasil belajar salah; Medium = hambatan akses/feedback; Low = penyempurnaan discoverability. Tidak ditemukan Critical pada cakupan yang dijalankan; ini bukan hasil penetration test penuh.

| ID | Severity | Halaman / reproduksi | Bukti akar masalah | Status / rekomendasi |
| --- | --- | --- | --- | --- |
| QA-F01 | High | S3: pilih salah lalu benar setelah feedback | callback selalu menulis `_answers[index]`; dapat menaikkan nilai menggunakan feedback | FIXED: pilihan terkunci setelah jawaban pertama. Widget regression membuktikan feedback pertama tetap. Sebelumnya masih bisa meninjau soal, sekarang tidak mengganti jawaban yang telah dinilai. |
| QA-F02 | High | S6: selesaikan latihan dengan skor0 | badge DIKUASAI hardcoded | FIXED: skor<80 menampilkan TERUS BERLATIH; widget regression skor0/100. |
| QA-F03 | Medium | Riwayat latihan setelah login API | loadAccount membuang answer_count/correct_count; UI menghitung dari answers kosong | FIXED: count server disimpan sebagai metadata tanpa mengarang jawaban/kunci; unit test3/2. |
| QA-F04 | High | G16 laporan: guru memiliki siswa dengan ID bukan1 / tidak ada siswa | dropdown initialValue1 tidak terdapat pada items | FIXED: pilih ID pertama yang benar-benar dapat diakses atau null; dua widget regression. Tidak mengubah hak akses. |
| QA-F05 | Medium | G1/G2/G9/S1/S6/S9 dan welcome->login, teks200% | Row anak tanpa batas dan tombol audio tinggi112 tetap | FIXED: flexible/wrap dan minimum height; sebelum7 overflow, sesudah248 render tanpa exception. [Sebelum](responsive-before.json), [sesudah](responsive-results.json). |
| QA-F06 | Medium | Upload saat ffprobe hilang di Windows | kode hanya mengenali exit127; executable tidak ditemukan dapat exit1 dan diperlakukan422 | FIXED: ExecutableFinder mengembalikan503 sebelum decode; api-probe.log. Full HTTP flow diulang dengan FFprobe tersedia. |
| QA-H01 | High | G4: login API guru, isi siswa, Simpan, lihat daftar; cari username di API | `_save` memanggil TeacherDemoStore.saveStudent tanpa request API; POST guru/siswa berjumlah0 | OPEN, runtime terbukti. [JSON](forms-e2e-results.json), [screenshot](evidence/guru/siswa/h01-student-local-save.png). Hubungkan mutasi administrasi ke endpoint existing dan refresh server; jangan menganggap penyimpanan lokal sebagai sukses persisten. Halaman kelas/materi/soal/profil terkait perlu kontrak sinkronisasi serupa; tidak semua mutasinya dieksekusi ulang. |
| QA-H02 | High | S3 mode API: ada tes aktif, tetapi katalog UI tidak memiliki soal diagnostik yang dapat dinilai lokal | halaman hanya memakai TeacherDemoStore.diagnosticQuestionsFor + completeDiagnostic lokal; API dengan benar tidak memberikan kunci pada siswa | OPEN. [Bukti tambahan](diagnostic-performance.json) bila tersedia; source StudentDiagnosticPage dan LearningDataController. Sambungkan start/answer/finish API, jangan membuka kunci jawaban ke klien. |
| QA-H03 | High | S7/G13: rekaman dan evaluasi melalui UI | tombol pratinjau/submitRecordingPreview tidak merekam/unggah microphone; guru memainkan simulasi | OPEN, batas implementasi terkonfirmasi source dan label UI. Backend upload/evaluasi teruji terpisah. Perlu implementasi perekaman/streaming nyata; pengujian mikrofon native SKIP, bukan PASS. |
| QA-M01 | Medium | S6 hasil, label nilai9 dan petunjuk11.5 | Colors.white70 di atas primary menghasilkan kontras sekitar3.84:1, kurang4.5:1 untuk teks kecil | OPEN: gunakan foreground yang memenuhi4.5:1 pada state hasil dan review visual. [Perhitungan](contrast-results.json). Palet utama tidak diganti dalam QA ini. |
| QA-M02 | Medium | G17 password/reset dan generator/ekspor | beberapa tombol menyatakan simulasi; tidak semua callback menuju API | OPEN: pisahkan kesiapan demo dari fitur operasional dalam dokumentasi rilis, lalu hubungkan endpoint. Bukan tombol mati jika menampilkan pratinjau, tetapi bukan perubahan akun/ekspor nyata. |
| QA-M03 | Medium | Login pada koneksi lambat | guard LearningSession.busy mencegah duplikasi, tetapi tombol tidak menampilkan busy state reaktif | OPEN: tampilkan status masuk/nonaktif sementara. Timeout dan recovery berfungsi pada E2E; loading tanpa akhir tidak diamati. |
| QA-L01 | Low | S11 strip alfabet horizontal | hanya sebagian huruf terlihat sekaligus; berikutnya/sebelumnya menyediakan alternatif | OPEN: evaluasi signifier scrolling bersama pengguna; tidak mengganti komposisi referensi pada QA ini. Seluruh26 huruf dapat dicapai melalui navigasi dan semua52 playback teruji. |

Tidak ada perbaikan pada 52 MP3, pitch, tempo, volume, pemetaan pelafalan, Arimo, logo, atau ilustrasi. Perubahan UI hanya menangani overflow dan informasi hasil yang salah. Tiga High yang terbuka adalah celah integrasi existing, tidak diselesaikan dengan sukses palsu atau membuka jawaban server ke siswa.
''')
    usability_rows = []
    for route in web['routes']:
        identifier = route['id']
        note = 'Render/responsif; interaksi lengkap belum diuji'
        if identifier in {'G1', 'S1'}:
            note = 'Login/feedback API diuji; busy signifier M03'
        elif identifier == 'G4':
            note = 'Validasi kosong diuji; persistensi H01 gagal'
        elif identifier == 'S3':
            note = 'Feedback lokal F01 fixed; API H02 terbuka'
        elif identifier == 'S6':
            note = 'Skor F02/F03 fixed; kontras hasil M01'
        elif identifier in {'S7', 'G13'}:
            note = 'Perekaman/penilaian UI simulasi H03'
        elif identifier == 'S11':
            note = 'Playback/filter/replay/cleanup tested; strip L01'
        elif identifier in {'G17', 'G8', 'G10', 'G16'}:
            note = 'Batas simulasi M02; laporan ID dinamis F04 fixed'
        usability_rows.append(f"| {identifier} `{route['path']}` | {note} | C | T* | C/T | C/O | C/T | C/T | C/T | C |")
    write('USABILITY-AUDIT.md', '''# Eight Golden Rules dan prinsip Norman

Acuan [Shneiderman](https://www.cs.umd.edu/users/ben/goldenrules.html). Audit expert melalui source, render, automated tests, dan interaksi runtime yang dicatat. Belum ada usability study bersama anak/guru. Penilaian bukan skor keberhasilan pengguna.

| Aturan | Penilaian dan bukti | Tindakan/status |
| --- | --- | --- |
| 1 Consistency | Arimo, warna, logo, layout dan navigasi dijaga; 31 route tetap. Nama tombol pratinjau tidak selalu setara dengan persistensi nyata | H01/H03/M02 terbuka; jangan menyamakan demo dengan produksi |
| 2 Universal usability | Lima viewport mobile, tablet, landscape dan200% teks diuji; tujuh overflow diperbaiki | 248 PASS; screen reader/native keyboard SKIP, kontras M01 terbuka |
| 3 Informative feedback | Error login, offline, HTTP500 dan timeout tampil; playback state/akhir dipantau | F02 label hasil fixed; M03 indikator busy belum ada |
| 4 Dialog closure | Latihan berakhir dengan hasil, API finish idempotent; form kembali ke daftar tetapi tidak tersimpan server | H01 closure tidak dapat dipercaya; H02 diagnostik API belum berakhir lewat UI |
| 5 Error prevention | Validasi form kosong, kredensial negatif, role/class ownership dan consent diuji; jawaban pertama diagnostik kini terkunci | F01/F06 fixed; alur UI belum boleh mengandalkan key server di klien |
| 6 Easy reversal | Filter, previous/next, back focus routes, dialog tutup dan retry audio tersedia; hasil server selesai idempotent | Diagnostik yang sudah mendapat feedback sengaja tidak dapat diubah agar penilaian tidak dimanipulasi; bukan undo data persisten |
| 7 User control | Tidak ada autoplay sebelum interaksi; audio berhenti saat berpindah halaman; login retry pulih | Perangkat native dan offline logout belum dieksekusi; H03 perekaman belum nyata |
| 8 Memory load | Label kapital/kecil, contoh kata, posisi filter dan navigasi tetap terlihat; field wajib berlabel | Keterbacaan teks kecil M01, discoverability strip L01 perlu ditindaklanjuti |

## Audit per halaman

C = ditinjau source/render, tanpa klaim setiap interaksi PASS; T = bukti interaksi/test tersedia pada sebagian state; O = temuan terbuka; T* = matriks responsive PASS, universal accessibility belum lengkap. Kolom C/T dan C/O harus dibaca bersama catatan per halaman; bukan penilaian otomatis semua tombol. Semua interaksi yang belum dieksekusi tetap termasuk gate SKIP.

| Halaman | Catatan | R1 | R2 | R3 | R4 | R5 | R6 | R7 | R8 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
''' + '\n'.join(usability_rows) + '''

## Don Norman

| Prinsip | Observasi | Status |
| --- | --- | --- |
| Affordance | Tombol speaker, next/back dan input berperilaku sebagai kontrol; target semantics sampel diuji | PASS sampel; seluruh modal belum dicakup |
| Signifiers | Kapital/kecil dan kata berlabel; strip horizontal hanya terlihat sebagian | L01; M03 status busy perlu jelas |
| Feedback | State audio dan error server informatif; label DIKUASAI sebelumnya salah | F02 fixed; persistensi H01 belum sesuai feedback |
| Mapping | Navigasi huruf mengikuti filter dan posisi aktif | Diuji Chrome/widget |
| Constraints | Role/class ownership server, consent dan jawaban diagnostik pertama membatasi tindakan | API/regression lulus |
| Discoverability | Header avatar guru dan More menu diuji di suite existing; 31 route dapat dirender | Semua cabang menu/modal belum dieksekusi ulang secara E2E |
| Conceptual model | Pengguna mengharapkan Simpan berarti data dapat dibuka dari perangkat lain | H01/H02/H03 melanggar ekspektasi sistem operasional; rilis penuh ditahan |
''')
    write('ACCESSIBILITY-AUDIT.md', '''# Accessibility dan responsive

Acuan [WCAG 2.2](https://www.w3.org/TR/WCAG22/). **Tidak ada klaim kepatuhan penuh WCAG AA**. Pemeriksaan otomatis semantics/ukuran target hanya sampel viewport awal; area scroll dan state dialog lain tidak otomatis tercakup.

| Pemeriksaan | Bukti | Status |
| --- | --- | --- |
| 320/360/390/414/430 x844 | Semua31 route pada masing-masing lebar | 155 PASS render |
| Tablet768x1024 | 31 route | 31 PASS render |
| Landscape844x390 | 31 route | 31 PASS render |
| Teks200% pada390x844 | 31 route, overflow sebelumnya7 | 31 PASS setelah fix |
| Labels, target44pt dan48dp | Login siswa, dashboard guru, Kenali Huruf, profil siswa | 12/12 guideline sampel PASS; accessibility-results.json |
| Keyboard Kenali Huruf | Existing alphabet_test pada320/390/768/1280, selection/filter/replay | PASS suite, bukan keyboard native seluruh31 route |
| Reduced motion | Existing test sound wave menghormati reduced motion | PASS komponen; semua animasi lain belum diaudit dinamis |
| Kontras utama | body11.40, muted5.17, tombol hijau6.02, biru6.64 | Memenuhi teks normal pada pasangan tersebut |
| Kontras hasil latihan | white70 di atas primary, label9/11.5 | FAIL3.84:1; QA-M01 Medium |
| Safe area/cutout/keyboard virtual | Hanya layout memakai SafeArea dan viewport logis | SKIP emulasi inset/perangkat nyata; tidak mengklaim bebas occlusion perangkat |
| Screen reader/focus order semua route | Tidak ada TalkBack/VoiceOver/NVDA dijalankan | SKIP; label guideline bukan uji screen reader |

Perbaikan F05: trailing login CTA dan aksi heading guru dibatasi Flexible hanya pada skala besar; teks progres membungkus; tombol audio memakai minimum tinggi sehingga dapat tumbuh. Tidak melakukan clamp text scale, tidak memotong teks agar test lolos, dan tidak mengganti font/komposisi referensi. Flex0 mempertahankan penempatan normal kedua CTA; tes UI terkait diulang setelah penyesuaian ini.

WCAG2.2 AA 2.5.8 memiliki target minimum24CSSpx dengan pengecualian; pemeriksaan iOS44/Android48 adalah standar ergonomi lebih ketat, bukan definisi WCAG yang sama. Label speaker, fokus dan teks alternatif di komponen memiliki tes existing. Text contrast guideline berbasis screenshot seluruh aplikasi belum dijalankan. Warna coral sampel dan angka warning pada contrast-results.json harus ditafsirkan sesuai ukuran/konteks; token sendiri bukan pelanggaran pada semua penggunaan.
''')
    write('REGRESSION-RESULTS.md', f'''# Regresi final dan perlindungan aset

| Pemeriksaan final | Hasil | Bukti |
| --- | --- | --- |
| Analyzer | PASS | analyze-final.log |
| Suite Flutter | {count} PASS,0 FAIL | tests-final.log |
| UI setelah pembatasan flex khusus teks besar | {targeted} PASS,0 FAIL (overlap) | visual-protection-regression.log |
| Matriks route/responsive | 248 PASS,0 FAIL | responsive-results.json |
| API HTTP suite | PASS | api-http-final.log / api-http-results.json |
| Ownership/retention/AI/FFprobe | 4 suite PASS | log final masing-masing |
| Web release | PASS build | build-web.log |
| APK debug | PASS build | build-apk.log |
| Audio | 52 SHA identik source/web/APK | protection-results.json / audio-sha256.json |
| Fonts/art/tokens/schema/inventory | Tidak ada diff tracked | protection-results.json |
| Native device / release signing | SKIP runtime; konfigurasi signing debug tetap | devices.log; tidak siap publikasi APK produksi |

Perubahan aplikasi: `login_page.dart`, `student_diagnostic_page.dart`, `student_practice_pages.dart`, `student_progress_page.dart`, `question_audio_button.dart`, `student_demo_store.dart`, `dashboard_page.dart`, `teacher_widgets.dart`, `reports_page.dart`. Perubahan backend terbatas `RecordingController.php` (penemuan executable FFprobe). Test tambahan: `final_qa_responsive_test.dart`, `final_qa_accessibility_test.dart`, `final_qa_reports_test.dart`, regresi pada widget/account_load, dan `api/tests/recording_probe.php`. Tooling QA ada di `tool/final_qa_*.py/php`; capture harness kini menerima URL build yang dikonfigurasi.

Tidak ada regenerasi/penggantian MP3, perubahan provider/model/pitch/rate/volume, SQL/schema/migrasi baru, logo/ilustrasi/font/token desain, atau route yang dihapus. Konfigurasi `.env` pengguna tidak diedit; seluruh override backend hanya environment proses QA. Private recording sintetis yang dibuat pengujian bukan audio Sofia dan hanya terkait database QA.

Bugfixed tidak sama dengan seluruh produk selesai: gate persistensi administrasi dan diagnostik UI/API tetap gagal, dan pipeline perekaman native belum tersedia. Sebelum rilis operasional, hubungkan ketiga alur, ulang uji dua perangkat/role pada database uji, selesaikan kontras state hasil, dan jalankan screen reader serta runtime Android/iOS. Tidak ada klaim regression-free terhadap state yang berstatus SKIP.
''')
    print(json.dumps({'flutterTests': count, 'gates': dict(totals), 'audioIdentical': 52}))


if __name__ == '__main__':
    main()
