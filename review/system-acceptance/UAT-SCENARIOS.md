# UAT Scenarios

**Ini internal acceptance oleh developer/automation, bukan UAT pengguna nyata.** 30 pemeriksaan berbasis skenario PASS, 0 FAIL pada hasil akhir; enam kelompok belum dijalankan tercatat terpisah. Dua guard console termasuk dalam angka 30. Tidak menganggap tiap baris sebagai alur bisnis independen atau menjumlahkan baseline 584.

Role actual: siswa dan guru. Guru juga melakukan administrasi; tidak ada akun/role administrator ketiga. UI website dan Flutter digunakan untuk task, API/SQL independen melengkapi bukti authorization, conflict, idempotensi dan persistensi.

| ID | Expected result | Actual result | Status |
|---|---|---|---|
| A01 | Required form prevents empty save | Native validation blocked empty class | PASS |
| A02 | Teacher administration create/edit persists in DB | {"class": 900122, "createdAndUpdatedThroughWebsite": true} | PASS |
| S01 | Student login and dashboard use actual account | Actual website student dashboard rendered | PASS |
| S02 | Kenali Huruf local letter/word audio can play/replay | Actual Sofia A/Apel decoded and played; baseline pronunciation approval unchanged | PASS |
| S03 | First answer persists before switching platforms | {"attempt": 904040, "answered": 1, "remaining": 1} | PASS |
| X01 | Website answer resumes at next question in frozen Flutter | Actual Flutter UI resumes question 2/2 with same account and practice ID | PASS |
| X02 | Flutter microphone capture/replay/upload completes real pending practice | {"attempt": 904040, "recording": 908016, "hardware": "Chrome virtual audio input, actual PCM capture"} | PASS |
| T01 | Website teacher plays private recording and saves actual evaluation | {"MC": 100, "oralMean": 90, "practiceMean": 95, "recording": 908016} | PASS |
| X03 | Website teacher feedback returns to Flutter student | Unique new evaluation comment visible in actual Flutter UI | PASS |
| S04 | Teacher feedback visible on website after fresh login | Unique evaluation and scores persisted after logout/login boundary | PASS |
| S05 | Website captures/replays/uploads actual WAV and waits for teacher | {"attempt": 904041, "recording": 908017, "noAutomatedGrade": true} | PASS |
| X04 | Flutter teacher evaluates website recording | {"MC": 100, "oralMean": 84, "practiceMean": 92} | PASS |
| X05 | Flutter evaluation reaches website student | Actual cross-platform feedback visible without local simulation | PASS |
| S06 | Diagnostic completes using server scoring | {"attempt": 900922, "serverScore": 100} | PASS |
| X06 | Website diagnostic progress appears after Flutter login | Actual Flutter progress contains completed diagnostic score | PASS |
| A03 | Administration update persists and reaches Flutter profile | Website name edit visible after actual Flutter login | PASS |
| A04 | Delete only newly created empty QA class persists | {"deletedEmptyQAFixture": 900123} | PASS |
| A05 | Class with learning history is protected | Actual DELETE rejected 409; class/student/history retained | PASS |
| A06 | Duplicate account rejected server-side | 422 validation; one student account remains | PASS |
| T02 | Teacher report uses actual scoped API PDF | {"bytes": 1909, "format": "PDF"} | PASS |
| SEC01 | Role and cross-teacher boundaries protect student/recording data | Student->guru 403; guru->siswa 403; other guru 404; anonymous audio 401 | PASS |
| SEC02 | Authorized recording remains private and no-store | {"bytes": 68310, "cacheControl": "no-store, private", "nosniff": "nosniff"} | PASS |
| SEC03 | Stale conflict rejected; identical retry is idempotent | 409 for changed stale revision; identical retry leaves revision unchanged | PASS |
| SEC04 | Repeat completion does not duplicate results | One evaluation; two question snapshots; repeated finish preserves completed result | PASS |
| S07 | Logout revokes session; fresh login retains both completed practices | Revoked token 401; both completed sessions persist in actual shared DTO | PASS |
| SYS01 | No unhandled Dart/JavaScript exception | {"website": [], "flutter": []} | PASS |
| A07 | Flutter administration update persists and is visible on website | Class edited from actual class action menu, then read by website and independent SQL | PASS |
| S08 | Visible website logout/relogin keeps saved results and other platform session | Normal logout UI revoked its token (401); fresh UI login retains feedback; Flutter session remains usable | PASS |
| SEC05 | Repeat upload on completed question is rejected without duplicate row | {"HTTP": 409, "recordingsForFirstAttempt": 1, "totalPracticeAttempts": 2} | PASS |
| SYS02 | Final focused roundtrip has no unhandled exceptions | {"website": [], "flutter": []} | PASS |

Bukti mentah: [scenarios.json](scenarios.json), [HTTP evidence](http-evidence.json), [DB integrity](data-integrity.json). Fixtures hanya pada DB QA. Nilai guru dimasukkan secara sengaja untuk menguji alur/formula; tidak menilai suara manusia atau merekayasa hasil produksi.

## Eight Golden Rules: observasi internal

| Aturan | Bukti task aktual | Batas acceptance |
|---|---|---|
| Consistency | Istilah siswa/guru, materi, rekaman, menunggu penilaian dan feedback tetap memiliki tujuan sama di kedua UI; round trip X01-X06. | Bukan penilaian konsistensi oleh pengguna atau pixel audit baru. |
| Universal usability | Skenario website dan Flutter 390x844 berhasil; subset keyboard/kontras sudah baseline refinement. | Native/hardware/AT dan peserta pemula masih L03-L06, tidak dianggap lulus. |
| Informative feedback | State siap, terkirim, menunggu guru dan hasil aktual mengikuti backend pada X02/S05/T01. | Pengumuman screen reader/manual belum diuji. |
| Dialog closure | Submit menghasilkan status/hasil tersimpan; feedback bertahan setelah login baru. S04/S07/S08. | Keterpahaman pesan oleh pembelajar belum dinilai. |
| Error prevention | Form kosong ditolak, username duplikat 422, kelas berisi riwayat 409; akses lintas role/owner ditolak. | Tidak mengulang seluruh validasi baseline. |
| Easy reversal | Edit dan revisi nilai existing berjalan; kelas kosong QA dapat dihapus lewat konfirmasi. Record ulang/cancel sudah diuji baseline. | Upload/penilaian bukan operasi bebas undo; tidak mengklaim pembalikan seluruh operasi atau menghapus rekaman pengguna. |
| User control | Record, stop, replay, kirim dan logout melalui interaksi UI aktual; tidak ada autoplay awal atau nilai AI palsu pada alur. | Input mikrofon virtual, bukan perangkat manusia. |
| Reduced short-term memory load | Jawaban pertama dan question snapshot bertahan saat beralih frontend; hasil evaluasi tersedia kembali tanpa memasukkan ulang jawaban. X01/S07. | Beban kognitif nyata memerlukan observasi peserta. |

## Prinsip Don Norman

| Prinsip | Observasi dari pelaksanaan |
|---|---|
| Affordance / signifier | Tombol bertuliskan Rekam bacaan, Hentikan, Dengarkan dan Simpan dapat dipakai menyelesaikan task. Antrean rekaman membutuhkan gesture horizontal; discoverability perlu UAT. |
| Feedback | State media dan pending teacher terlihat; nilai/komentar baru kembali ke siswa, bukan sekadar snackbar lokal. |
| Mapping | Pertanyaan/jawaban terkait attempt yang sama lintas platform; ketepatan/kelancaran dan mean practice sesuai formula server. |
| Constraints | Guardian fixture true/AI false; role/ownership, record-completed guard dan version check membatasi aksi sesuai kontrak. Negative guardian revocation tetap bukti baseline, tidak diuji ulang di sini. |
| Discoverability | Automation menemukan kontrol dengan instrumentation dan label; ini tidak membuktikan peserta menemukan alur tanpa bantuan. L06 wajib. |
| Conceptual model | Siswa mengirim rekaman, guru memberi evaluasi, siswa membaca hasil. Tidak ada klaim penilaian manusia otomatis atau diagnostik yang akurasinya sudah tervalidasi. |

## Acceptance pengguna: belum selesai

Tidak ada peserta, kepuasan pengguna, angka waktu tugas, sign-off atau persetujuan formal yang diisi secara rekaan. Gunakan [manual guide](MANUAL-TESTING-GUIDE.md) untuk task yang sama dengan siswa/guru/pengelola sebenarnya. Temuan usability manusia dapat membuka bug baru walaupun automation lulus.
