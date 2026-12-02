# Dokumentasi visual aplikasi mobile BACATEPAT

116 PNG baru: **86 tampilan/state** dan 30 pendamping viewport. **31/31 route** terambil.

## Lingkungan dan metode

- Rendering aktual `BacaTepatApp` melalui Flutter Web release di Chrome; bukan mockup atau hasil rekonstruksi UI.
- Viewport konsisten **390 × 844 logical px**, DPR 2. PNG viewport berukuran **780 × 1688 px**. Ini bukan capture emulator/perangkat Android atau iOS.
- Halaman panjang di-scroll melalui `ScrollPosition` asli. PNG full-page menyambung piksel dari tangkapan scroll aktual, tanpa mengubah layout; app bar dan navigasi bawah disertakan sekali. Pendamping `-viewport.png` menyimpan tampilan layar pertama.
- Dialog, bottom sheet, menu dan kalender direkam pada viewport aktual. Form soal panjang dilengkapi capture bagian bawah. Kalender tidak diekspansi menjadi seluruh bulan/tahun.
- Akun/data demo bawaan: guru Rina Marlina dan siswa Andi/Siti/Bunga/Dimas. Tidak memakai akun/database backend atau data pengguna nyata. Latihan, diagnostik, draf dan evaluasi dijalankan lewat UI, hanya tersimpan di RAM proses demo.
- `API_BASE_URL` tidak diaktifkan. Tidak ada perubahan UI, database, audio atau fungsi aplikasi. Debug banner dinonaktifkan oleh aplikasi asli; capture yang gagal tidak dimasukkan.
- State kosong, izin wali belum tersedia dan materi tanpa soal adalah state produk asli. Capture yang memuat pesan error/validasi tidak disertakan.
- Sebagian hasil draf/evaluasi memerlukan navigasi ulang pada mode demo untuk menampilkan data terbaru; source fitur tidak diubah.

## Cakupan

| Role | Route termasuk login | Tampilan/state |
|---|---:|---:|
| Umum | 1 | 1 |
| Guru | 19 | 47 |
| Siswa | 11 | 38 |

Guru mencakup dashboard, siswa/izin wali, kelas, materi/generator, soal/generator, diagnostik, rekaman/evaluasi, perkembangan, laporan dan profil/pengaturan. Siswa mencakup login, beranda, diagnostik, pembelajaran, Kenali Huruf/filter/pemutaran, latihan/hasil, rekaman/izin, evaluasi, perkembangan dan profil/teks besar.

## Belum tersedia / tidak diambil

- **Tidak ada route mobile normal yang gagal diambil (31/31).**
- Register mandiri tidak diimplementasikan sebagai halaman mobile. Akun siswa dikelola melalui `/guru/siswa/form`; form tambah dan ubah siswa sudah disertakan. Tidak membuat halaman register palsu.
- Tidak ada route pengaturan terpisah: pengaturan siswa berada di `/siswa/profil`, pengaturan guru/retensi rekaman di `/guru/profil`, dan pengaturan laporan di `/guru/laporan`; semuanya tercakup.
- Mobile hanya memiliki role Guru/Siswa pada `NavigationPlan`. Tidak ditemukan halaman mobile Admin/Wali.
- Dialog izin OS, keyboard native dan status bar Android/iOS tidak diambil. Rekaman/evaluasi pada mode demo merupakan simulasi aplikasi bawaan; tidak memakai mikrofon nyata.
- Halaman error/akses ditolak, login gagal dan loading sementara sengaja tidak dimasukkan sebagai screenshot dokumentasi sukses.

- State hasil generator soal dengan draf belum lengkap tidak disertakan karena menampilkan pesan validasi. Halaman generator awal, dialog edit draf, dan variasi form soal tetap tercakup.

## Daftar screenshot

Tautan **PNG** membuka full-page jika halaman dapat di-scroll, atau viewport untuk halaman pendek/dialog. Tautan **viewport** adalah pendamping layar pertama. Urutan file dipertahankan per role/modul.

| No. | Role | ID / route | Halaman atau state | PNG | Viewport |
|---:|---|---|---|---|---|
| 1 | Umum | W0 · `/welcome` | Pembuka | [PNG](mobile-390x844/public/akun/00-pembuka.png) | — |
| 2 | Guru | G1 · `/guru/login` | Login Guru | [PNG](mobile-390x844/guru/akun/01-login-guru.png) | [viewport](mobile-390x844/guru/akun/01-login-guru-viewport.png) |
| 3 | Guru | G17 · `/guru/profil` | Profil | [PNG](mobile-390x844/guru/akun/17-profil.png) | — |
| 4 | Guru | G17 · `/guru/profil` | dialog ganti kata sandi | [PNG](mobile-390x844/guru/akun/25-dialog-ganti-kata-sandi.png) | — |
| 5 | Guru | G11 · `/guru/diagnostik` | Tes Diagnostik | [PNG](mobile-390x844/guru/diagnostik/11-tes-diagnostik.png) | — |
| 6 | Guru | G12 · `/guru/diagnostik/hasil` | Hasil Diagnostik | [PNG](mobile-390x844/guru/diagnostik/12-hasil-diagnostik.png) | — |
| 7 | Guru | G19 · `/guru/diagnostik/tambah` | Buat Tes Diagnostik | [PNG](mobile-390x844/guru/diagnostik/19-buat-tes-diagnostik.png) | [viewport](mobile-390x844/guru/diagnostik/19-buat-tes-diagnostik-viewport.png) |
| 8 | Guru | G12 · `/guru/diagnostik/hasil` | Hasil diagnostik: jawaban siswa demo | [PNG](mobile-390x844/guru/diagnostik/35-hasil-diagnostik-terisi.png) | — |
| 9 | Guru | G13 · `/guru/rekaman` | Evaluasi Rekaman | [PNG](mobile-390x844/guru/evaluasi/13-evaluasi-rekaman.png) | [viewport](mobile-390x844/guru/evaluasi/13-evaluasi-rekaman-viewport.png) |
| 10 | Guru | G13 · `/guru/rekaman` | Evaluasi guru: form penilaian demo terisi | [PNG](mobile-390x844/guru/evaluasi/40-evaluasi-form-terisi.png) | [viewport](mobile-390x844/guru/evaluasi/40-evaluasi-form-terisi-viewport.png) |
| 11 | Guru | G13 · `/guru/rekaman` | Evaluasi guru: penilaian tersimpan dalam RAM demo | [PNG](mobile-390x844/guru/evaluasi/41-evaluasi-tersimpan.png) | [viewport](mobile-390x844/guru/evaluasi/41-evaluasi-tersimpan-viewport.png) |
| 12 | Guru | G13 · `/guru/rekaman` | Evaluasi Rekaman | [PNG](mobile-390x844/guru/evaluasi/48-evaluasi-tanpa-persetujuan-ai.png) | [viewport](mobile-390x844/guru/evaluasi/48-evaluasi-tanpa-persetujuan-ai-viewport.png) |
| 13 | Guru | G5 · `/guru/kelas` | Data Kelas | [PNG](mobile-390x844/guru/kelas/05-data-kelas.png) | — |
| 14 | Guru | G18 · `/guru/kelas/form` | Tambah Kelas | [PNG](mobile-390x844/guru/kelas/18-tambah-kelas.png) | — |
| 15 | Guru | G18 · `/guru/kelas/form` | ubah kelas | [PNG](mobile-390x844/guru/kelas/22-ubah-kelas.png) | — |
| 16 | Guru | G5 · `/guru/kelas` | Menu aksi kelas | [PNG](mobile-390x844/guru/kelas/43-menu-aksi-kelas.png) | — |
| 17 | Guru | G15 · `/guru/perkembangan` | Grafik Perkembangan | [PNG](mobile-390x844/guru/laporan/15-grafik-perkembangan.png) | [viewport](mobile-390x844/guru/laporan/15-grafik-perkembangan-viewport.png) |
| 18 | Guru | G16 · `/guru/laporan` | Laporan | [PNG](mobile-390x844/guru/laporan/16-laporan.png) | [viewport](mobile-390x844/guru/laporan/16-laporan-viewport.png) |
| 19 | Guru | G16 · `/guru/laporan` | Laporan | [PNG](mobile-390x844/guru/laporan/26-dialog-pratinjau-laporan.png) | — |
| 20 | Guru | G16 · `/guru/laporan` | pilih periode laporan | [PNG](mobile-390x844/guru/laporan/29-pilih-periode-laporan.png) | — |
| 21 | Guru | G15 · `/guru/perkembangan` | Grafik perkembangan: hasil sesi demo | [PNG](mobile-390x844/guru/laporan/37-grafik-perkembangan-terisi.png) | [viewport](mobile-390x844/guru/laporan/37-grafik-perkembangan-terisi-viewport.png) |
| 22 | Guru | G16 · `/guru/laporan` | Laporan | [PNG](mobile-390x844/guru/laporan/45-periode-laporan-input-tanggal.png) | — |
| 23 | Guru | G6 · `/guru/materi` | Bank Materi | [PNG](mobile-390x844/guru/materi/06-bank-materi.png) | — |
| 24 | Guru | G7 · `/guru/materi/tambah` | Tambah Materi | [PNG](mobile-390x844/guru/materi/07-tambah-materi.png) | — |
| 25 | Guru | G8 · `/guru/materi/generator` | Generator Materi AI | [PNG](mobile-390x844/guru/materi/08-generator-materi-ai.png) | [viewport](mobile-390x844/guru/materi/08-generator-materi-ai-viewport.png) |
| 26 | Guru | G7 · `/guru/materi/tambah` | ubah materi | [PNG](mobile-390x844/guru/materi/21-ubah-materi.png) | — |
| 27 | Guru | G8 · `/guru/materi/generator` | generator materi hasil | [PNG](mobile-390x844/guru/materi/31-generator-materi-hasil.png) | [viewport](mobile-390x844/guru/materi/31-generator-materi-hasil-viewport.png) |
| 28 | Guru | G6 · `/guru/materi` | filter aspek materi | [PNG](mobile-390x844/guru/materi/34-filter-aspek-materi.png) | — |
| 29 | Guru | G6 · `/guru/materi` | Bank Materi | [PNG](mobile-390x844/guru/materi/44-menu-aksi-materi.png) | — |
| 30 | Guru | G2 · `/guru` | Dashboard | [PNG](mobile-390x844/guru/ringkasan/02-dashboard.png) | [viewport](mobile-390x844/guru/ringkasan/02-dashboard-viewport.png) |
| 31 | Guru | G2 · `/guru` | menu lainnya | [PNG](mobile-390x844/guru/ringkasan/23-menu-lainnya.png) | — |
| 32 | Guru | G2 · `/guru` | Dashboard: hasil belajar terisi | [PNG](mobile-390x844/guru/ringkasan/38-dashboard-setelah-belajar.png) | [viewport](mobile-390x844/guru/ringkasan/38-dashboard-setelah-belajar-viewport.png) |
| 33 | Guru | G3 · `/guru/siswa` | Data Siswa | [PNG](mobile-390x844/guru/siswa/03-data-siswa.png) | — |
| 34 | Guru | G4 · `/guru/siswa/form` | Tambah/Ubah Siswa | [PNG](mobile-390x844/guru/siswa/04-tambah-ubah-siswa.png) | [viewport](mobile-390x844/guru/siswa/04-tambah-ubah-siswa-viewport.png) |
| 35 | Guru | G14 · `/guru/siswa/detail` | Detail Siswa | [PNG](mobile-390x844/guru/siswa/14-detail-siswa.png) | [viewport](mobile-390x844/guru/siswa/14-detail-siswa-viewport.png) |
| 36 | Guru | G4 · `/guru/siswa/form` | ubah siswa | [PNG](mobile-390x844/guru/siswa/20-ubah-siswa.png) | [viewport](mobile-390x844/guru/siswa/20-ubah-siswa-viewport.png) |
| 37 | Guru | G14 · `/guru/siswa/detail` | pilih rekomendasi | [PNG](mobile-390x844/guru/siswa/27-pilih-rekomendasi.png) | — |
| 38 | Guru | G14 · `/guru/siswa/detail` | alasan rekomendasi | [PNG](mobile-390x844/guru/siswa/30-alasan-rekomendasi.png) | — |
| 39 | Guru | G14 · `/guru/siswa/detail` | Detail siswa: ringkasan hasil belajar | [PNG](mobile-390x844/guru/siswa/36-detail-siswa-terisi.png) | [viewport](mobile-390x844/guru/siswa/36-detail-siswa-terisi-viewport.png) |
| 40 | Guru | G3 · `/guru/siswa` | Data Siswa | [PNG](mobile-390x844/guru/siswa/42-menu-aksi-siswa.png) | — |
| 41 | Guru | G9 · `/guru/soal` | Bank Soal | [PNG](mobile-390x844/guru/soal/09-bank-soal.png) | [viewport](mobile-390x844/guru/soal/09-bank-soal-viewport.png) |
| 42 | Guru | G10 · `/guru/soal/generator` | Generator Soal AI | [PNG](mobile-390x844/guru/soal/10-generator-soal-ai.png) | [viewport](mobile-390x844/guru/soal/10-generator-soal-ai-viewport.png) |
| 43 | Guru | G9 · `/guru/soal` | dialog buat soal | [PNG](mobile-390x844/guru/soal/24-dialog-buat-soal.png) | — |
| 44 | Guru | G9 · `/guru/soal` | ubah soal | [PNG](mobile-390x844/guru/soal/28-ubah-soal.png) | — |
| 45 | Guru | G10 · `/guru/soal/generator` | dialog edit draf soal | [PNG](mobile-390x844/guru/soal/33-dialog-edit-draf-soal.png) | — |
| 46 | Guru | G9 · `/guru/soal` | menu aksi soal | [PNG](mobile-390x844/guru/soal/39-menu-aksi-soal.png) | — |
| 47 | Guru | G9 · `/guru/soal` | Bank Soal | [PNG](mobile-390x844/guru/soal/46-dialog-buat-soal-bagian-bawah.png) | — |
| 48 | Guru | G9 · `/guru/soal` | Bank Soal | [PNG](mobile-390x844/guru/soal/47-dialog-soal-baca-lisan.png) | — |
| 49 | Siswa | S1 · `/siswa/login` | Login Siswa | [PNG](mobile-390x844/siswa/akun/01-login-siswa.png) | [viewport](mobile-390x844/siswa/akun/01-login-siswa-viewport.png) |
| 50 | Siswa | S10 · `/siswa/profil` | Profil | [PNG](mobile-390x844/siswa/akun/10-profil.png) | — |
| 51 | Siswa | S10 · `/siswa/profil` | profil teks besar | [PNG](mobile-390x844/siswa/akun/16-profil-teks-besar.png) | — |
| 52 | Siswa | S3 · `/siswa/diagnostik` | Tes Diagnostik | [PNG](mobile-390x844/siswa/belajar/03-tes-diagnostik.png) | — |
| 53 | Siswa | S4 · `/siswa/latihan` | Latihan Membaca | [PNG](mobile-390x844/siswa/belajar/04-latihan-membaca.png) | [viewport](mobile-390x844/siswa/belajar/04-latihan-membaca-viewport.png) |
| 54 | Siswa | S5 · `/siswa/latihan/materi` | Detail Materi | [PNG](mobile-390x844/siswa/belajar/05-detail-materi.png) | — |
| 55 | Siswa | S6 · `/siswa/latihan/kerjakan` | Pengerjaan Latihan | [PNG](mobile-390x844/siswa/belajar/06-pengerjaan-latihan.png) | — |
| 56 | Siswa | S7 · `/siswa/rekaman` | Rekaman Suara | [PNG](mobile-390x844/siswa/belajar/07-rekaman-suara.png) | — |
| 57 | Siswa | S11 · `/siswa/latihan/kenali-huruf` | Kenali Huruf | [PNG](mobile-390x844/siswa/belajar/11-kenali-huruf.png) | [viewport](mobile-390x844/siswa/belajar/11-kenali-huruf-viewport.png) |
| 58 | Siswa | S11 · `/siswa/latihan/kenali-huruf` | kenali huruf vokal | [PNG](mobile-390x844/siswa/belajar/12-kenali-huruf-vokal.png) | [viewport](mobile-390x844/siswa/belajar/12-kenali-huruf-vokal-viewport.png) |
| 59 | Siswa | S11 · `/siswa/latihan/kenali-huruf` | kenali huruf konsonan | [PNG](mobile-390x844/siswa/belajar/13-kenali-huruf-konsonan.png) | [viewport](mobile-390x844/siswa/belajar/13-kenali-huruf-konsonan-viewport.png) |
| 60 | Siswa | S5 · `/siswa/latihan/materi` | detail materi kata | [PNG](mobile-390x844/siswa/belajar/14-detail-materi-kata.png) | — |
| 61 | Siswa | S5 · `/siswa/latihan/materi` | detail materi kalimat | [PNG](mobile-390x844/siswa/belajar/15-detail-materi-kalimat.png) | — |
| 62 | Siswa | S7 · `/siswa/rekaman` | Rekaman: akun demo tanpa persetujuan wali | [PNG](mobile-390x844/siswa/belajar/17-rekaman-belum-ada-izin.png) | — |
| 63 | Siswa | S7 · `/siswa/rekaman` | Rekaman demo: sedang merekam | [PNG](mobile-390x844/siswa/belajar/18-rekaman-berlangsung.png) | — |
| 64 | Siswa | S7 · `/siswa/rekaman` | Rekaman demo: siap dikirim | [PNG](mobile-390x844/siswa/belajar/19-rekaman-siap-kirim.png) | — |
| 65 | Siswa | S7 · `/siswa/rekaman` | Rekaman demo: terkirim | [PNG](mobile-390x844/siswa/belajar/20-rekaman-terkirim.png) | — |
| 66 | Siswa | S11 · `/siswa/latihan/kenali-huruf` | Kenali Huruf: C terpilih | [PNG](mobile-390x844/siswa/belajar/21-kenali-huruf-c.png) | [viewport](mobile-390x844/siswa/belajar/21-kenali-huruf-c-viewport.png) |
| 67 | Siswa | S11 · `/siswa/latihan/kenali-huruf` | Kenali Huruf: pemutaran contoh kata | [PNG](mobile-390x844/siswa/belajar/22-kenali-huruf-audio-kata.png) | — |
| 68 | Siswa | S6 · `/siswa/latihan/kerjakan` | Latihan: jawaban dipilih | [PNG](mobile-390x844/siswa/belajar/23-latihan-jawaban-dipilih.png) | — |
| 69 | Siswa | S6 · `/siswa/latihan/kerjakan` | Latihan: hasil sesi selesai | [PNG](mobile-390x844/siswa/belajar/24-latihan-hasil.png) | — |
| 70 | Siswa | S3 · `/siswa/diagnostik` | Diagnostik: jawaban dipilih | [PNG](mobile-390x844/siswa/belajar/26-diagnostik-jawaban-dipilih.png) | — |
| 71 | Siswa | S3 · `/siswa/diagnostik` | Diagnostik: hasil sesi selesai | [PNG](mobile-390x844/siswa/belajar/27-diagnostik-hasil.png) | [viewport](mobile-390x844/siswa/belajar/27-diagnostik-hasil-viewport.png) |
| 72 | Siswa | S3 · `/siswa/diagnostik` | Diagnostik: tes sudah dikerjakan | [PNG](mobile-390x844/siswa/belajar/28-diagnostik-sudah-selesai.png) | — |
| 73 | Siswa | S6 · `/siswa/latihan/kerjakan` | latihan jawaban belum tepat | [PNG](mobile-390x844/siswa/belajar/32-latihan-jawaban-belum-tepat.png) | — |
| 74 | Siswa | S4 · `/siswa/latihan` | latihan filter kata | [PNG](mobile-390x844/siswa/belajar/33-latihan-filter-kata.png) | — |
| 75 | Siswa | S6 · `/siswa/latihan/kerjakan` | latihan kata | [PNG](mobile-390x844/siswa/belajar/34-latihan-kata.png) | — |
| 76 | Siswa | S6 · `/siswa/latihan/kerjakan` | latihan kalimat | [PNG](mobile-390x844/siswa/belajar/35-latihan-kalimat.png) | — |
| 77 | Siswa | S11 · `/siswa/latihan/kenali-huruf` | Kenali Huruf: Z terpilih, pemutaran selesai | [PNG](mobile-390x844/siswa/belajar/38-kenali-huruf-z.png) | [viewport](mobile-390x844/siswa/belajar/38-kenali-huruf-z-viewport.png) |
| 78 | Siswa | S2 · `/siswa` | Beranda | [PNG](mobile-390x844/siswa/beranda/02-beranda.png) | — |
| 79 | Siswa | S2 · `/siswa` | Beranda: riwayat belajar terisi | [PNG](mobile-390x844/siswa/beranda/29-beranda-setelah-belajar.png) | — |
| 80 | Siswa | S8 · `/siswa/evaluasi` | Hasil Evaluasi | [PNG](mobile-390x844/siswa/perkembangan/08-hasil-evaluasi.png) | — |
| 81 | Siswa | S9 · `/siswa/perkembangan` | Perkembangan Saya | [PNG](mobile-390x844/siswa/perkembangan/09-perkembangan-saya.png) | [viewport](mobile-390x844/siswa/perkembangan/09-perkembangan-saya-viewport.png) |
| 82 | Siswa | S9 · `/siswa/perkembangan` | Perkembangan: setelah latihan aktual di demo | [PNG](mobile-390x844/siswa/perkembangan/25-perkembangan-setelah-latihan.png) | [viewport](mobile-390x844/siswa/perkembangan/25-perkembangan-setelah-latihan-viewport.png) |
| 83 | Siswa | S9 · `/siswa/perkembangan` | Perkembangan: latihan dan diagnostik terisi | [PNG](mobile-390x844/siswa/perkembangan/30-perkembangan-terisi.png) | [viewport](mobile-390x844/siswa/perkembangan/30-perkembangan-terisi-viewport.png) |
| 84 | Siswa | S8 · `/siswa/evaluasi` | Evaluasi: rekaman demo menunggu guru | [PNG](mobile-390x844/siswa/perkembangan/31-evaluasi-menunggu-guru.png) | — |
| 85 | Siswa | S8 · `/siswa/evaluasi` | Evaluasi siswa: hasil penilaian guru demo | [PNG](mobile-390x844/siswa/perkembangan/36-evaluasi-sudah-dinilai.png) | — |
| 86 | Siswa | S8 · `/siswa/evaluasi` | Evaluasi siswa: rincian penilaian guru | [PNG](mobile-390x844/siswa/perkembangan/37-detail-evaluasi-dialog.png) | — |

## Pemeriksaan dan reproduksi

116 file PNG lolos pemeriksaan format/dimensi/integritas; checksum seluruh 86 capture utama cocok. Seluruh 31 route tercakup, tanpa kegagalan capture/network pada manifest akhir. Screenshot ditinjau melalui contact sheet dan pemeriksaan gambar penuh pada halaman panjang/modal; 52 aset audio tetap cocok dengan fingerprint produksi.

- [Manifest route, state dan SHA-256](mobile-390x844/manifest.json)
- [Hasil verifikasi](mobile-390x844/verification.json)
- Build harness: `flutter build web --no-pub --target tool/screenshot_app.dart --base-href /build/visual-capture/ --output build/visual-capture`.
- Server lokal: `python tool/audio_test_server.py` dari folder `mobile`.
- Automasi capture: `tool/capture_mobile_screens.py`, `tool/capture_mobile_states.py`, `tool/capture_mobile_dialogs.py`, `tool/capture_mobile_overlays.py`, lalu `tool/capture_mobile_corrections.py`. Menggunakan Chrome CDP dan dependency Python lokal yang sudah tersedia (`websocket-client`, Pillow).
- Indeks/verifikasi: `python tool/document_mobile_screens.py`. Harness terpisah hanya menambahkan navigasi/inspeksi untuk capture dan menjalankan app/widget/demo store asli.
- PNG lama di root folder ini serta subfolder `final/` dipertahankan sebagai arsip dan **tidak dihitung** dalam dokumentasi baru.
