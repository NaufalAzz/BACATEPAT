# Hasil pengujian aktual

| Gate | Hasil |
| --- | --- |
| Analyzer | PASS |
| Flutter automated suite | PASS |
| 248 responsive renders | PASS |
| 12 sampled semantics guidelines | PASS |
| Live API diagnostic/practice/evaluation flow | PASS |
| Cross-class ownership | PASS |
| Recording retention | PASS |
| AI worker mocked | PASS |
| Missing FFprobe recovery | PASS |
| 31 Chrome route renders | PASS |
| 52 Chrome local MP3 playbacks | PASS |
| 52 Edge local MP3 media probe | PASS |
| Chrome interaction/error recovery | PASS |
| Live teacher empty form validation | PASS |
| Web release build | PASS |
| APK debug build | PASS |
| Protected audio/fonts/tokens/routes | PASS |
| UI student save persists to API | FAIL |
| API diagnostic available in Flutter | FAIL |
| Native device execution | SKIP |
| iOS build/device | SKIP |
| TalkBack/VoiceOver/NVDA | SKIP |
| All buttons and every modal permutation | SKIP |
| Native microphone end-to-end | SKIP |
| Sustained memory/jank/load soak | SKIP |
| Full WCAG conformance | SKIP |

## Bukti dan cakupan

| Lapisan | PASS / FAIL / SKIP | Bukti |
| --- | --- | --- |
| Automated Flutter | 117 / 0 / 0 | [tests-final.log](tests-final.log); unit/store/widget, bukan perangkat fisik |
| UI regression setelah perlindungan komposisi normal | 18 / 0 / 0 | [visual-protection-regression.log](visual-protection-regression.log), overlap dengan suite penuh |
| Responsive render | 248 / 0 / 0 | [responsive-results.json](responsive-results.json): 31 route x 8 kondisi |
| Semantics guideline sampel | 12 / 0 / 0 | [accessibility-results.json](accessibility-results.json): 4 viewport awal x label/44pt/48dp |
| Chrome route | 31 / 0 / 0 | [web-e2e-results.json](web-e2e-results.json), session demo untuk inventaris route |
| Audio Chrome | 52 / 0 / 0 | ended event setelah interaksi pada player asli; no autoplay, max satu, cleanup |
| Audio Edge | 52 / 0 / 0 | [audio-edge-playback.json](audio-edge-playback.json): started/progressed/ended pada probe media, bukan seluruh UI |
| HTTP API | suite PASS, 92 request | [api-http-final.log](api-http-final.log), [transaksi request/status](api-http-results.json) |
| Ownership/retention/AI/probe | 4 / 0 / 0 suite | api-ownership-final.log, api-retention-final.log, api-ai-worker-final.log, api-probe.log |
| Persistensi formulir UI | 0 / 1 / 0 | [forms-e2e-results.json](forms-e2e-results.json), [screenshot](evidence/guru/siswa/h01-student-local-save.png) |

HTTP existing menguji login, role siswa ditolak di endpoint guru, kelas/siswa/materi/soal/tes sintetis, diagnostik idempotent, snapshot, latihan, progres, pendampingan, PDF, consent rekaman, WAV sintetis, evaluasi/revisi konflik409, pemisahan antarsiswa, hasil bertahan setelah login ulang, dan token ditolak setelah logout. Tambahan negatif: input kosong/pendek, username mirip injeksi SQL, role salah, anonim, bearer tidak valid. AI eksternal tidak diakses. Temuan diagnostik menggunakan siswa fixture peer yang belum mengerjakan tes, bukan Andi yang memiliki riwayat selesai.

Chrome login merupakan Flutter -> HTTP -> Laravel -> MySQL aktual. Skenario HTTP500 diinjeksi pada transport Chrome; offline melalui Network.emulateNetworkConditions; timeout melalui latency18s terhadap batas client15s; recovery login dengan latency250ms dan throughput64KB/s. Ini bukan bukti backend benar-benar mengalami gangguan500 atau outage produksi. Satu ERR_INTERNET_DISCONNECTED adalah injeksi yang disengaja. Tidak ada Runtime.exceptionThrown pada sesi yang selesai.

## Inventaris route

PASS pada tabel berikut berarti halaman menghasilkan render tanpa Flutter error pada state demo/argumen fixture, bukan setiap tombol menulis database. API live diuji pada login/profil dan formulir yang dinyatakan di atas. State detail tanpa argumen dapat berupa guard/empty state yang sah.

| ID | Route | Role | Hasil |
| --- | --- | --- | --- |
| W0 | `/welcome` | public | PASS render |
| G1 | `/guru/login` | guru | PASS render |
| G2 | `/guru` | guru | PASS render |
| G3 | `/guru/siswa` | guru | PASS render |
| G4 | `/guru/siswa/form` | guru | PASS render |
| G5 | `/guru/kelas` | guru | PASS render |
| G6 | `/guru/materi` | guru | PASS render |
| G7 | `/guru/materi/tambah` | guru | PASS render |
| G8 | `/guru/materi/generator` | guru | PASS render |
| G9 | `/guru/soal` | guru | PASS render |
| G10 | `/guru/soal/generator` | guru | PASS render |
| G11 | `/guru/diagnostik` | guru | PASS render |
| G12 | `/guru/diagnostik/hasil` | guru | PASS render |
| G13 | `/guru/rekaman` | guru | PASS render |
| G14 | `/guru/siswa/detail` | guru | PASS render |
| G15 | `/guru/perkembangan` | guru | PASS render |
| G16 | `/guru/laporan` | guru | PASS render |
| G17 | `/guru/profil` | guru | PASS render |
| G18 | `/guru/kelas/form` | guru | PASS render |
| G19 | `/guru/diagnostik/tambah` | guru | PASS render |
| S11 | `/siswa/latihan/kenali-huruf` | siswa | PASS render |
| S1 | `/siswa/login` | siswa | PASS render |
| S2 | `/siswa` | siswa | PASS render |
| S3 | `/siswa/diagnostik` | siswa | PASS render |
| S4 | `/siswa/latihan` | siswa | PASS render |
| S5 | `/siswa/latihan/materi` | siswa | PASS render |
| S6 | `/siswa/latihan/kerjakan` | siswa | PASS render |
| S7 | `/siswa/rekaman` | siswa | PASS render |
| S8 | `/siswa/evaluasi` | siswa | PASS render |
| S9 | `/siswa/perkembangan` | siswa | PASS render |
| S10 | `/siswa/profil` | siswa | PASS render |

## Security dan integritas data

Role/ownership dan logout token diuji HTTP pada database uji; session guard deeplink juga diuji widget. Error login tidak mengembalikan password; LearningDataController secara eksplisit memilih field siswa tanpa password_hash, dan opsi siswa tidak memuat is_correct (assert existing HTTP suite). Flutter memakai flutter_secure_storage; alur login web benar-benar menulis token, tetapi cold-reload restore dan Keystore/Keychain native belum diuji. Sanctum/password hashing dan allowlist CORS ditinjau source; ini bukan penetration test atau pembuktian kriptografi. CORS origin QA berhasil digunakan melalui browser; seluruh origin negatif/status akun nonaktif belum dieksekusi ulang.

Satu string username mirip injeksi ditolak401; tidak menyimpulkan semua endpoint kebal injeksi. Validasi password pendek, role, consent, konflik revisi409, duplikasi completion dan pemisahan antarsiswa diuji. Database schema/seed pengguna tidak diedit; migrasi hanya pada instance QA. Private WAV sintetis dibuat endpoint recording pada storage lokal untuk database QA; tidak ada file rekaman pengguna dihapus. Endpoint deployment HTTPS, konfigurasi production, backup restore, rate-limit load test dan penilaian keamanan dependensi mendalam belum diverifikasi. APK tetap memakai konfigurasi signing debug existing; tidak untuk publikasi store.

## Performance dan reliability

Waktu siap harness awal yang terukur: 3.96 detik, termasuk startup Chrome dan wait harness. Navigasi per-route mencakup wait tetap0.85s sehingga bukan benchmark render murni. Median request API lokal 628ms, maksimum 3661ms; ini bukan SLO produksi. [diagnostic-performance.json](diagnostic-performance.json) mencatat heap sebelum/sesudah20 transisi dan120 interval requestAnimationFrame idle. Sampel mencatat frame>50ms; ini observasi headless pada mesin uji, bukan bukti jank native atau penyebab spesifik. Tidak ditemukan loop request tak terbatas pada sesi terbatas ini. Tidak ada klaim bebas memory leak/frame jank: pengujian soak dan profiling native belum dijalankan.

## Kendala dan cara ulang

Tidak semua permutasi modal, tombol edit/hapus/generator, session race, seluruh UI browser Edge, atau virtual keyboard native diuji. Registry routes dan widget suite tidak membuktikan seluruh state tersebut. Tidak ada register publik pada inventaris; akun siswa dibuat oleh guru.

Dari mobile: `flutter analyze --no-pub`, `flutter test --no-pub --reporter expanded`, `flutter build web --release --no-pub`, `flutter build apk --debug --no-pub`. Gunakan log command yang disimpan untuk wrapper SDK setempat. Harness E2E: target `tool/screenshot_app.dart`, output `build/final-qa-web`, `--base-href=/build/final-qa-web/`, `--dart-define=API_BASE_URL=http://127.0.0.1:8008/api/v1`, server `tool/audio_test_server.py`, lalu `python tool/final_qa_web.py`. Database dan kredensial yang digunakan harus database demo terisolasi, bukan produksi.

Percobaan awal harness salah base-href dan pembacaan strip horizontal diperbaiki; playback tidak diganti. Uji semantics awal memiliki handle teardown pada harness dan diperbaiki sebelum suite final. Alur API awal gagal422 karena FFprobe tidak tersedia, lalu dependencia QA dipasang secara lokal, bug error503 diperbaiki, dan suite diulang. Log awal disimpan sebagai bukti; status final berasal dari log final.
