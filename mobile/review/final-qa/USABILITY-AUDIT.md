# Eight Golden Rules dan prinsip Norman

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
| W0 `/welcome` | Render/responsif; interaksi lengkap belum diuji | C | T* | C/T | C/O | C/T | C/T | C/T | C |
| G1 `/guru/login` | Login/feedback API diuji; busy signifier M03 | C | T* | C/T | C/O | C/T | C/T | C/T | C |
| G2 `/guru` | Render/responsif; interaksi lengkap belum diuji | C | T* | C/T | C/O | C/T | C/T | C/T | C |
| G3 `/guru/siswa` | Render/responsif; interaksi lengkap belum diuji | C | T* | C/T | C/O | C/T | C/T | C/T | C |
| G4 `/guru/siswa/form` | Validasi kosong diuji; persistensi H01 gagal | C | T* | C/T | C/O | C/T | C/T | C/T | C |
| G5 `/guru/kelas` | Render/responsif; interaksi lengkap belum diuji | C | T* | C/T | C/O | C/T | C/T | C/T | C |
| G6 `/guru/materi` | Render/responsif; interaksi lengkap belum diuji | C | T* | C/T | C/O | C/T | C/T | C/T | C |
| G7 `/guru/materi/tambah` | Render/responsif; interaksi lengkap belum diuji | C | T* | C/T | C/O | C/T | C/T | C/T | C |
| G8 `/guru/materi/generator` | Batas simulasi M02; laporan ID dinamis F04 fixed | C | T* | C/T | C/O | C/T | C/T | C/T | C |
| G9 `/guru/soal` | Render/responsif; interaksi lengkap belum diuji | C | T* | C/T | C/O | C/T | C/T | C/T | C |
| G10 `/guru/soal/generator` | Batas simulasi M02; laporan ID dinamis F04 fixed | C | T* | C/T | C/O | C/T | C/T | C/T | C |
| G11 `/guru/diagnostik` | Render/responsif; interaksi lengkap belum diuji | C | T* | C/T | C/O | C/T | C/T | C/T | C |
| G12 `/guru/diagnostik/hasil` | Render/responsif; interaksi lengkap belum diuji | C | T* | C/T | C/O | C/T | C/T | C/T | C |
| G13 `/guru/rekaman` | Perekaman/penilaian UI simulasi H03 | C | T* | C/T | C/O | C/T | C/T | C/T | C |
| G14 `/guru/siswa/detail` | Render/responsif; interaksi lengkap belum diuji | C | T* | C/T | C/O | C/T | C/T | C/T | C |
| G15 `/guru/perkembangan` | Render/responsif; interaksi lengkap belum diuji | C | T* | C/T | C/O | C/T | C/T | C/T | C |
| G16 `/guru/laporan` | Batas simulasi M02; laporan ID dinamis F04 fixed | C | T* | C/T | C/O | C/T | C/T | C/T | C |
| G17 `/guru/profil` | Batas simulasi M02; laporan ID dinamis F04 fixed | C | T* | C/T | C/O | C/T | C/T | C/T | C |
| G18 `/guru/kelas/form` | Render/responsif; interaksi lengkap belum diuji | C | T* | C/T | C/O | C/T | C/T | C/T | C |
| G19 `/guru/diagnostik/tambah` | Render/responsif; interaksi lengkap belum diuji | C | T* | C/T | C/O | C/T | C/T | C/T | C |
| S11 `/siswa/latihan/kenali-huruf` | Playback/filter/replay/cleanup tested; strip L01 | C | T* | C/T | C/O | C/T | C/T | C/T | C |
| S1 `/siswa/login` | Login/feedback API diuji; busy signifier M03 | C | T* | C/T | C/O | C/T | C/T | C/T | C |
| S2 `/siswa` | Render/responsif; interaksi lengkap belum diuji | C | T* | C/T | C/O | C/T | C/T | C/T | C |
| S3 `/siswa/diagnostik` | Feedback lokal F01 fixed; API H02 terbuka | C | T* | C/T | C/O | C/T | C/T | C/T | C |
| S4 `/siswa/latihan` | Render/responsif; interaksi lengkap belum diuji | C | T* | C/T | C/O | C/T | C/T | C/T | C |
| S5 `/siswa/latihan/materi` | Render/responsif; interaksi lengkap belum diuji | C | T* | C/T | C/O | C/T | C/T | C/T | C |
| S6 `/siswa/latihan/kerjakan` | Skor F02/F03 fixed; kontras hasil M01 | C | T* | C/T | C/O | C/T | C/T | C/T | C |
| S7 `/siswa/rekaman` | Perekaman/penilaian UI simulasi H03 | C | T* | C/T | C/O | C/T | C/T | C/T | C |
| S8 `/siswa/evaluasi` | Render/responsif; interaksi lengkap belum diuji | C | T* | C/T | C/O | C/T | C/T | C/T | C |
| S9 `/siswa/perkembangan` | Render/responsif; interaksi lengkap belum diuji | C | T* | C/T | C/O | C/T | C/T | C/T | C |
| S10 `/siswa/profil` | Render/responsif; interaksi lengkap belum diuji | C | T* | C/T | C/O | C/T | C/T | C/T | C |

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
