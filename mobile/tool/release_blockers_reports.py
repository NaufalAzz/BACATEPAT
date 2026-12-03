"""Write QA deliverables only after their referenced evidence passes."""
import hashlib,json,re,zipfile
from pathlib import Path
ROOT=Path(__file__).resolve().parents[1];OUT=ROOT/'review/release-blockers'
def read(path):
    raw=path.read_bytes();return raw.decode('utf-16' if raw.startswith(b'\xff\xfe') else 'utf-8').replace('\r','')
def log(name):return read(OUT/'logs'/name)
def js(name):return json.loads((OUT/name).read_text(encoding='utf-8'))
def write(name,text): (OUT/name).write_text(text.strip()+'\n',encoding='utf-8')

def main():
    tests=log('flutter-tests-final.log');assert 'All tests passed!' in tests and 'Some tests failed' not in tests
    count=int(re.findall(r'\+(\d+): All tests passed',tests)[-1])
    assert 'No issues found!' in log('analyze-final.log')
    assert 'Built build' in log('build-web-release.log') and 'Built build' in log('build-apk.log')
    ui=js('ui-e2e-results.json');edge=js('edge-recording-results.json');api=js('api-contract-results.json');http=js('api-http-results.json')
    assert len(ui['checks'])==22 and all(c['result']=='PASS' for c in ui['checks']) and not ui['runtimeErrors']
    assert len(edge['checks'])==5 and all(c['result']=='PASS' for c in edge['checks']) and not edge['runtimeErrors']
    assert all(c['result']=='PASS' for c in api) and http['status']=='PASS'
    atomic=json.loads(log('backend-atomic.log'));assert atomic['FAIL']==0
    assert all(c['exit']==0 for c in js('php-lint.json'))
    for name,phrase in [('ownership.log','Cross-class authorization passed'),('retention.log','Audio retention passed'),('ai-worker.log','AI draft and consent checks passed'),('probe.log','Missing FFprobe recovery passed')]:assert phrase in log(name)
    baseline=json.loads((ROOT/'review/redesign/audio-before.json').read_text(encoding='utf-8'))
    rows=[]
    with zipfile.ZipFile(ROOT/'build/app/outputs/flutter-apk/app-debug.apk') as apk:
        for path,expected in baseline.items():
            hashes={'source':hashlib.sha256((ROOT/path).read_bytes()).hexdigest(),
                'web':hashlib.sha256((ROOT/'build/web/assets'/path).read_bytes()).hexdigest(),
                'e2eWeb':hashlib.sha256((ROOT/'build/release-blockers-web/assets'/path).read_bytes()).hexdigest(),
                'apk':hashlib.sha256(apk.read('assets/flutter_assets/'+path)).hexdigest()}
            assert all(value==expected for value in hashes.values()),path
            rows.append({'path':path,'sha256':expected,'verified':hashes})
    assert len(rows)==52
    write('audio-sha256.json',json.dumps({'count':52,'sourcePASS':52,'webPASS':52,'e2eWebPASS':52,'apkPASS':52,'files':rows},indent=2))
    skip=[
      ('Native device execution','SKIP','AVD API37 tersedia, tetapi dua boot read-only gagal: minimum commit RAM 4096 MB, tersisa 3769 lalu 3527 MB. Tidak ada perangkat Android fisik terhubung.'),
      ('iOS build/device','SKIP','Host Windows tidak menyediakan Xcode atau perangkat iOS.'),
      ('TalkBack/VoiceOver/NVDA','SKIP','Audit pembaca layar manual belum dijalankan. Semantics otomatis hanya sampel.'),
      ('All buttons and every modal permutation','SKIP','22 cek UI Chrome, 5 cek Edge dan suite Flutter memperluas cakupan; kombinasi seluruh tombol/modal pada semua role belum exhaustif.'),
      ('Native microphone end-to-end','SKIP','Capture web diuji dengan WAV sintetis. Emulator gagal boot; capture ucapan manusia Android/iOS belum diuji.'),
      ('Sustained memory/jank/load soak','SKIP','Tidak ada soak panjang atau bukti ketiadaan memory leak. Kegagalan RAM emulator adalah kendala host, bukan hasil profiler aplikasi.'),
      ('Full WCAG conformance','SKIP','248 render responsif dan 12 sampel guideline tidak membuktikan kepatuhan penuh WCAG 2.2 AA.'),
    ]
    gates=['Administrasi API/persistensi','Diagnostik UI aktual','Recording web Chrome/Edge','Authorization/retention/FFprobe/AI mocked','Alur HTTP existing','Regresi Flutter/responsif','Analyzer dan PHP lint','Web release aplikasi utama','APK debug QA','Perlindungan audio/desain/route','Recovery UI dan single playback']
    write('gate-results.json',json.dumps({'totals':{'PASS':len(gates),'FAIL':0,'SKIP':len(skip)},'gates':[[g,'PASS'] for g in gates]+[list(s) for s in skip],'emulatorBootstrap':{'FAIL':2,'applicationExecuted':False}},indent=2))
    summary=f"""# Resolve Release Blockers - BACATEPAT

3 Desember 2026. **Belum dinyatakan siap rilis lintas platform.** Integrasi web/backend lulus pemeriksaan yang dijalankan; verifikasi recording native dan iOS masih terhalang lingkungan.

Gate fungsional: **11 PASS / 0 FAIL / 7 SKIP** ([rincian](gate-results.json)). Terpisah dari gate aplikasi, **dua percobaan boot emulator gagal sebelum aplikasi dijalankan**. SKIP tidak dihitung sebagai PASS.

| Blocker QA sebelumnya | Perbaikan dan hasil |
| --- | --- |
| H01: administrasi hanya store lokal | Form dan mutasi produksi memakai API, refresh cache, validasi server, loading/error, serta perlindungan submit ganda. Simpan siswa terbukti bertahan setelah reload/login ulang. PASS web/API. |
| H02: diagnostik aktif tidak muncul | UI memakai endpoint aktif, snapshot soal, jawaban, dan penyelesaian server. Tidak membutuhkan kunci jawaban di client. PASS web/API. |
| H03: rekaman/evaluasi simulasi | Capture mikrofon nyata, WAV lokal sementara, replay, upload privat, dan penilaian guru aktual. PASS Chrome/Edge dengan input sintetis; native SKIP. |

- Flutter **{count} PASS / 0 FAIL**, termasuk 248 render (31 route x 8 konfigurasi) dan 12 sampel guideline semantics. Analyzer bersih; PHP lint 10/10.
- UI Chrome **22 PASS**, Edge **5 PASS**. Kontrak API **{len(api)} PASS**; transaksi/ownership tambahan **{atomic['PASS']} PASS**; alur HTTP existing PASS dengan {len(http['requests'])} request tercatat (termasuk respons negatif yang diharapkan/retry).
- Web release aplikasi utama dan APK debug QA berhasil. APK adalah bukti kompilasi, belum bukti runtime Android.
- **52 SHA-256 Sofia identik** pada source, web utama, web E2E, dan APK. Logo, Arimo, ilustrasi, token, dan definisi 31 route tetap.
- Satu migrasi minimal: `students.teacher_support_required`, default false. Hanya diterapkan ke database QA port 3308; database pengguna dan `.env` tidak diubah. Jalankan migrasi pada DB tujuan sebelum memakai backend baru.

Bukti: [Integrasi](INTEGRATION-RESULTS.md), [Recording](RECORDING-TESTS.md), [Regresi](REGRESSION-RESULTS.md). Screenshot [recording aktual](evidence/recording-actual.png) memakai input WAV sintetis melalui mikrofon browser, bukan rekaman suara manusia.
"""
    write('SUMMARY.md',summary)
    write('INTEGRATION-RESULTS.md',f"""# Hasil integrasi

Database: `bacatepat_qa_20261203`, MySQL localhost:3308; API localhost:8008. Semua fixture sintetis. Tidak ada layanan AI berbayar dipanggil; worker AI diuji dengan fake HTTP existing.

## Akar masalah dan implementasi

Administrasi sebelumnya mengubah `TeacherDemoStore`/`StudentDemoStore` saja. `AdminApi` kini mengirim mutasi sebelum memuat ulang akun. `apiAction` menyediakan loading, membatasi submit ganda, mempertahankan form pada kegagalan, dan hanya menutup form setelah sukses. Respons mutasi yang sudah dikonfirmasi dipertahankan selama retry refresh pada sesi yang sama.

Mutasi yang dihubungkan: kelas tambah/edit/hapus; siswa tambah/edit/pindah kelas/status/persetujuan/reset password; materi tambah/edit/arsip/publikasi; soal tambah/edit/review/hapus; pembuatan/aktivasi diagnostik; profil/password/retensi; rekomendasi/pendampingan; generator melalui antrean server existing; evaluasi/revisi rekaman; ekspor PDF privat. Preferensi tampilan perangkat tetap memakai mekanisme existing.

Halaman `const` di dalam listener juga menahan refresh tampilan. Factory halaman kini membuat widget baru dengan state yang tetap dipertahankan. Guard role mencegah halaman lama membaca sesi siswa setelah pergantian akun. `AccountRefresh` memuat data saat masuk halaman dan menyediakan pull-to-refresh/error/retry.

Diagnostik siswa sebelumnya memerlukan soal lokal dengan kunci, sedangkan API sengaja tidak membagikan kunci kepada siswa. UI kini memakai kontrak `/siswa/diagnostik/aktif`, `/mulai`, `/hasil/{{id}}/jawaban`, `/selesai`; nilai/status berasal dari server. Soal lisan memakai konteks attempt/soal aktual. `waiting_teacher` tidak diubah menjadi nilai buatan.

## Backend minimal

- Siswa, kelas, dan consent dari satu form disimpan atomik; kegagalan pemindahan me-rollback perubahan profil. Pergantian nama wali mengosongkan checkbox izin pada UI untuk dikonfirmasi kembali.
- Metadata stimulus, hint, explanation, AI-generated, evaluation ID/revision dan penanda pendampingan masuk katalog akun. Revisi soal yang sudah dirujuk membuat versi baru, menjaga soal dan opsi lama.
- Endpoint snapshot baca-saja `GET /siswa/{{kind}}/hasil/{{id}}/soal` memverifikasi kepemilikan dan membantu konfirmasi upload saat respons hilang; tidak membocorkan kunci.
- Audio privat ditolak setelah consent wali dicabut. Authorization role/kelas tetap server-side.
- Migrasi tunggal `2026_12_03_000001_persist_teacher_support_flag.php` menambah boolean pada students; tidak membuat tabel skor/audio baru. Diperlukan karena penanda manual sebelumnya tidak mempunyai penyimpanan server.

## Bukti

| Suite | Hasil |
| --- | --- |
| [Kontrak API](api-contract-results.json) | {len(api)} PASS / 0 FAIL |
| [Transaksi/versi/password/role](logs/backend-atomic.log) | {atomic['PASS']} PASS / 0 FAIL; rollback setelah tes |
| [Alur HTTP existing](api-http-results.json) | PASS, {len(http['requests'])} request tercatat |
| [Chrome UI](ui-e2e-results.json) | 22 PASS / 0 FAIL |
| [Ownership](logs/ownership.log), [retensi](logs/retention.log), [worker AI](logs/ai-worker.log), [FFprobe](logs/probe.log) | 4 suite PASS |

Chrome menguji login, form kosong, offline, retry, simpan, reload/login ulang, diagnostik server, recording/upload, playback privat guru, penilaian 85/80 pada fixture QA, dan unduhan PDF dengan header `%PDF-`. Nilai fixture menguji persistensi, bukan kemampuan membaca atau akurasi AI.

File utama: `core/api/admin_api.dart`, `bacatepat_api.dart`, `learning_session.dart`, `core/components/api_action.dart`, `account_refresh.dart`, handler form teacher, factory teacher/student, DTO store, serta controller API terkait. Rute mobile tidak ditambah/dihapus.

## Menjalankan

Terapkan `php artisan migrate` dari folder `api` pada DB tujuan yang benar. Jalankan backend Laravel dan Flutter dengan `--dart-define=API_BASE_URL=<alamat API>/api/v1`. Web release memakai API same-origin jika URL tidak diberikan; Android membutuhkan alamat server yang dapat dijangkau perangkat. Release tidak memakai store demo kecuali dibangun eksplisit dengan `BACATEPAT_DEMO=true`.

Tool QA: `tool/release_blockers_api.py`, `tool/release_blockers_e2e.py`, `tool/release_blockers_edge.py`; `api/tests/release_blockers.php` menolak database non-QA. Gunakan API/DB QA yang disebutkan di atas, bukan DB pengguna. Generator AI membutuhkan konfigurasi/worker existing; tanpa konfigurasi UI menampilkan error 503, bukan draf simulasi produksi.
""")
    write('RECORDING-TESTS.md',"""# Pengujian recording

## Implementasi

Timer/preview simulasi diganti `record` 7.2.0 untuk stream PCM 16-bit mono 16 kHz. Durasi berasal dari jumlah sampel aktual; WAV dibentuk tanpa mengubah audio Sofia. Batas 60 detik, penolakan rekaman kurang dari satu detik/kosong, cancel/rerecord, replay aktual, status playback dari event player, dan cleanup route/background tersedia. `audioplayers` 6.8.1 dipakai untuk rekaman privat, bukan untuk mengganti player Sofia.

Permission Android: `RECORD_AUDIO`; iOS: `NSMicrophoneUsageDescription`; web: izin mikrofon pada HTTPS/localhost. Error permission, NotFoundError, timeout, stream interruption dan unggahan ditangani. Prompt mikrofon mempunyai deadline; cleanup yang menunggu respons OS tidak menahan loading UI.

`LearningAudioFocus` menghentikan sumber aktif sebelum recording/playback lain. Generation guard membatalkan operasi terlambat. PCM berada di memori sampai diunggah; file cache playback native yang dibuat dari bytes dibersihkan saat cancel/dispose. Backend menyimpan rekaman privat dengan bearer authorization dan consent; tidak membuat hasil membaca palsu. Dua tombol sumber audio tetap independen dengan satu pemutaran aktif.

## Hasil aktual

- Chrome: deny permission lalu grant/retry, NotFoundError yang diinjeksi, capture melalui getUserMedia, cancel, stop, replay, klik cepat, upload, dan perpindahan materi diuji. Track mikrofon benar-benar ended setelah stop/cancel.
- WAV upload diperiksa: RIFF/WAVE, mono, PCM16, 16000 Hz, durasi 1-60 detik. File kemudian diunduh oleh guru melalui API privat dan diputar; penilaian guru tersimpan pada server.
- Sofia dihentikan sebelum capture; maksimum satu media aktif, playbackRate dan volume tetap 1. Tidak ada fallback Inggris/laki-laki/browser TTS baru.
- Edge: prompt aktual API, penolakan izin, capture, stop track, replay dan cleanup ketika meninggalkan route lulus (5 cek). Event exception JavaScript diaktifkan.
- Semua input browser adalah WAV sintetis melalui perangkat capture virtual browser. Ini menguji pipeline actual, **bukan validasi ucapan manusia atau naturalitas**.

Bukti: [Chrome](ui-e2e-results.json), [Edge](edge-recording-results.json), [screenshot](evidence/recording-actual.png), [SHA-256](audio-sha256.json). WAV uji tersimpan hanya di `.dart_tool/release-blockers-captured.wav` dan storage privat QA, tidak ditambahkan sebagai aset pembelajaran.

## Native dan kendala

APK debug berhasil dibangun dengan plugin native. AVD `Medium_Phone_API_37.0` dicoba dua kali secara read-only, headless, no-audio, no-snapshot-save. Image menaikkan RAM menjadi 4096 MB walau diminta 1536 MB. Windows commit tersisa 3769 MB, lalu 3527 MB; kedua boot gagal sebelum adb mengenali perangkat. WHPX tersedia. Hanya daemon Gradle milik build QA ini dihentikan untuk percobaan kedua; pengaturan memori host dan data AVD tidak diubah.

Lihat [boot pertama](logs/emulator-runtime-error.log), [retry](logs/emulator-retry-error.log), [inventaris AVD](logs/emulators.log), dan [devices](logs/devices.json).

`integration_test/release_blockers_test.dart` dan `tool/release_blockers_native.py` disiapkan untuk login API, dialog permission OS, penolakan input virtual senyap, dan playback Sofia native. **Belum dijalankan; SKIP, bukan PASS.** Jalankan hanya pada emulator QA serial `emulator-5580` yang dimulai read-only, dengan API QA 8008 dan fixture.json.

Ucapan manusia pada Android/iOS, gangguan panggilan telepon, permission native setelah background, speaker fisik, dan Xcode/iOS masih memerlukan verifikasi perangkat. Tidak ada klaim perekaman mobile atau kualitas suara lulus hanya dari build.
""")
    skip_table='\n'.join('| '+name+' | '+status+' | '+reason+' |' for name,status,reason in skip)
    write('REGRESSION-RESULTS.md',f"""# Hasil regresi

| Pemeriksaan yang dijalankan | Hasil dan bukti |
| --- | --- |
| Flutter automated tests | {count} PASS / 0 FAIL, [log](logs/flutter-tests-final.log) |
| Analyzer/type checking | PASS, [log](logs/analyze-final.log) |
| PHP lint | 10 PASS / 0 FAIL, [JSON](php-lint.json) |
| Web release aplikasi utama | PASS, [log](logs/build-web-release.log) |
| APK debug QA | PASS, [log](logs/build-apk.log) |
| Source/web utama/web E2E/APK Sofia | 52/52 SHA-256 identik pada masing-masing, [manifest](audio-sha256.json) |
| Responsif | 248 render: 31 route x 8 konfigurasi; lebar 320/360/390/414/430, tablet 768, landscape 844x390, text scale 200% |
| Semantics | 12 sampel guideline existing lulus; bukan audit screen reader penuh |
| Chrome UI terintegrasi | 22 PASS / 0 FAIL, [bukti](ui-e2e-results.json) |
| Edge recording | 5 PASS / 0 FAIL, [bukti](edge-recording-results.json) |

Dua FAIL lama (simpan siswa tidak persisten; diagnostik API tidak muncul) kini mempunyai bukti UI/API PASS. Regresi yang ditemukan selama implementasi juga diperbaiki: antrean fokus audio menahan playback; halaman lama membaca sesi yang sudah berubah; listener dengan child const menahan pembaruan data; tab kelas memanjang pada banyak kelas; slider retensi menolak nilai server di bawah 90. Tes khusus pembaruan halaman dan retensi ditambahkan.

File terlindungi: aset Sofia, font Arimo, logo/ilustrasi, `core/theme`, serta `app/navigation_plan.dart` tidak berubah. Perubahan UI dibatasi pada state nyata, error/retry, pembaruan data, filter kelas yang dapat di-scroll, dan rentang slider yang sesuai API. Tidak ada redesign.

## Investigasi tujuh SKIP sebelumnya

| Pemeriksaan | Status sekarang | Alasan/batas bukti |
| --- | --- | --- |
{skip_table}

Kesiapan rilis lintas platform masih ditahan oleh verifikasi native/perangkat dan aksesibilitas manual yang belum tersedia. Temuan Medium kontras kecil `white70` pada hasil dari QA sebelumnya tetap tercatat di [audit sebelumnya](../final-qa/ACCESSIBILITY-AUDIT.md); tidak ada klaim WCAG penuh atau redesign untuk menutup temuan itu.

Artefak: `mobile/build/web/`, `mobile/build/app/outputs/flutter-apk/app-debug.apk`. APK debug dikonfigurasi untuk API QA emulator `http://10.0.2.2:8008/api/v1`, bukan alamat produksi atau APK bertanda tangan rilis. Build JavaScript digunakan; WASM tidak ditargetkan. Warning KGP dari flutter_tts existing tidak menyebabkan kegagalan APK saat ini.
""")
    print(json.dumps({'gates':{'PASS':11,'FAIL':0,'SKIP':7},'flutterTests':count,'chrome':22,'edge':5,'audio':52}))
if __name__=='__main__':main()
