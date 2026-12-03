# Pemetaan halaman

Route menggunakan hash, misalnya `/#/guru/siswa`, sehingga hosting statis tidak memerlukan backend website baru. Gambar referensi hanya dipakai untuk comparison, bukan background UI. `design-desktop-pages` berisi 17 PNG 1440×1200, README dan manifest; tidak ada source CSS/font desktop yang membuktikan font lain. Arimo lokal dan aset BACATEPAT existing digunakan.

| Referensi | Role | Route website |
|---|---|---|
| 01 pembuka | publik | `/` |
| 02 login siswa | publik | `/login/siswa` |
| 03 login guru | publik | `/login/guru` |
| 04 beranda | siswa | `/siswa/beranda` |
| 05 daftar latihan | siswa | `/siswa/latihan` |
| 06 Kenali Huruf | siswa | `/siswa/huruf` |
| 07 pengerjaan | siswa | `/siswa/kerjakan` |
| 08 kemajuan | siswa | `/siswa/kemajuan` |
| 09 profil | siswa | `/siswa/profil` |
| 10 ringkasan | guru | `/guru/ringkasan` |
| 11 data siswa | guru | `/guru/siswa` |
| 12 kelas | guru | `/guru/kelas` |
| 13 bank materi | guru | `/guru/materi` |
| 14 evaluasi rekaman | guru | `/guru/rekaman` |
| 15 menu lainnya | guru | `/guru/lainnya` |
| 16 profil | guru | `/guru/profil` |
| 17 formulir | guru | `/guru/formulir/:jenis` |

14 pola tambahan: `/siswa/materi/:id`, `/siswa/diagnostik`, `/siswa/riwayat`, `/siswa/evaluasi`, `/guru/siswa/:id`, `/guru/kelas/:id`, `/guru/materi/:id`, `/guru/soal`, `/guru/soal/:id`, `/guru/diagnostik`, `/guru/diagnostik/:id`, `/guru/perkembangan`, `/guru/laporan`, `/guru/pendampingan`.

Formulir: `kelas`, `siswa`, `materi`, `soal`, `diagnostik`; edit memakai `?id=...`. Detail siswa menyediakan reset password, consent, rekomendasi dan pendampingan. Dialog akun/preferensi, status/hapus, AI dan penilaian memakai elemen HTML nyata.

17 referensi tercakup, 31 pola route website tersedia; tidak mengubah daftar 31 route mobile. Tidak ada halaman register publik karena endpoint registrasi tidak tersedia. Penggantian password siswa dilakukan guru sesuai otorisasi backend. Generation AI berhasil belum tercakup karena provider/kredensial tidak aktif; tidak dibuat hasil palsu.
