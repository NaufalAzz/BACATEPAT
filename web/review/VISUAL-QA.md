# Visual comparison desktop

> Pembaruan: [Final refinement](refinement/SUMMARY.md) menyelesaikan dua temuan kontras dan menyediakan bukti visual/regresi terbaru. Isi laporan di bawah adalah baseline implementasi sebelum refinement.

17 PNG referensi, masing-masing 1440×1200, sudah diperiksa individual. Bukti rendering aktual berada di [visual-qa](visual-qa/): 17 screenshot halaman, 17 side-by-side, 17 overlay, 17 diff, [contact sheet](visual-qa/contact-sheet.png), [MAE](visual-qa/comparison.json). Halaman panjang disimpan full-page; comparison memakai crop viewport 1440×1200.

Refinement nyata: proporsi/posisi orbit dan kartu ba/ca, headline pembuka berdasarkan ukuran glyph gambar, split login 43/57, posisi/form login, sidebar dan header, capital/lowercase/label huruf, speaker/wave, filter/grid/navigasi, panel contoh kata, komposisi dua kolom kemajuan, progress materi/kelas, formulir dan evaluasi. Setelah koreksi dilakukan capture/comparison ulang. Font Arimo dan gambar brand/nav/avatar/apple/wave berasal dari aset existing, bukan logo/ilustrasi generik.

| Referensi | MAE akhir | Screenshot / comparison |
|---|---:|---|
| 01-pembuka | 3.902 | [halaman](visual-qa/01-pembuka.png), [side-by-side](visual-qa/01-pembuka-side-by-side.png), [overlay](visual-qa/01-pembuka-overlay.png), [diff](visual-qa/01-pembuka-diff.png) |
| 02-login-siswa | 2.706 | [halaman](visual-qa/02-login-siswa.png), [side-by-side](visual-qa/02-login-siswa-side-by-side.png), [overlay](visual-qa/02-login-siswa-overlay.png), [diff](visual-qa/02-login-siswa-diff.png) |
| 03-login-guru | 2.954 | [halaman](visual-qa/03-login-guru.png), [side-by-side](visual-qa/03-login-guru-side-by-side.png), [overlay](visual-qa/03-login-guru-overlay.png), [diff](visual-qa/03-login-guru-diff.png) |
| 04-siswa-beranda | 6.588 | [halaman](visual-qa/04-siswa-beranda.png), [side-by-side](visual-qa/04-siswa-beranda-side-by-side.png), [overlay](visual-qa/04-siswa-beranda-overlay.png), [diff](visual-qa/04-siswa-beranda-diff.png) |
| 05-siswa-daftar-latihan | 5.834 | [halaman](visual-qa/05-siswa-daftar-latihan.png), [side-by-side](visual-qa/05-siswa-daftar-latihan-side-by-side.png), [overlay](visual-qa/05-siswa-daftar-latihan-overlay.png), [diff](visual-qa/05-siswa-daftar-latihan-diff.png) |
| 06-siswa-kenali-huruf | 3.490 | [halaman](visual-qa/06-siswa-kenali-huruf.png), [side-by-side](visual-qa/06-siswa-kenali-huruf-side-by-side.png), [overlay](visual-qa/06-siswa-kenali-huruf-overlay.png), [diff](visual-qa/06-siswa-kenali-huruf-diff.png) |
| 07-siswa-pengerjaan-latihan | 4.265 | [halaman](visual-qa/07-siswa-pengerjaan-latihan.png), [side-by-side](visual-qa/07-siswa-pengerjaan-latihan-side-by-side.png), [overlay](visual-qa/07-siswa-pengerjaan-latihan-overlay.png), [diff](visual-qa/07-siswa-pengerjaan-latihan-diff.png) |
| 08-siswa-kemajuan | 4.397 | [halaman](visual-qa/08-siswa-kemajuan.png), [side-by-side](visual-qa/08-siswa-kemajuan-side-by-side.png), [overlay](visual-qa/08-siswa-kemajuan-overlay.png), [diff](visual-qa/08-siswa-kemajuan-diff.png) |
| 09-siswa-profil | 2.186 | [halaman](visual-qa/09-siswa-profil.png), [side-by-side](visual-qa/09-siswa-profil-side-by-side.png), [overlay](visual-qa/09-siswa-profil-overlay.png), [diff](visual-qa/09-siswa-profil-diff.png) |
| 10-guru-ringkasan | 5.869 | [halaman](visual-qa/10-guru-ringkasan.png), [side-by-side](visual-qa/10-guru-ringkasan-side-by-side.png), [overlay](visual-qa/10-guru-ringkasan-overlay.png), [diff](visual-qa/10-guru-ringkasan-diff.png) |
| 11-guru-data-siswa | 7.660 | [halaman](visual-qa/11-guru-data-siswa.png), [side-by-side](visual-qa/11-guru-data-siswa-side-by-side.png), [overlay](visual-qa/11-guru-data-siswa-overlay.png), [diff](visual-qa/11-guru-data-siswa-diff.png) |
| 12-guru-data-kelas | 14.113 | [halaman](visual-qa/12-guru-data-kelas.png), [side-by-side](visual-qa/12-guru-data-kelas-side-by-side.png), [overlay](visual-qa/12-guru-data-kelas-overlay.png), [diff](visual-qa/12-guru-data-kelas-diff.png) |
| 13-guru-bank-materi | 7.512 | [halaman](visual-qa/13-guru-bank-materi.png), [side-by-side](visual-qa/13-guru-bank-materi-side-by-side.png), [overlay](visual-qa/13-guru-bank-materi-overlay.png), [diff](visual-qa/13-guru-bank-materi-diff.png) |
| 14-guru-evaluasi-rekaman | 10.665 | [halaman](visual-qa/14-guru-evaluasi-rekaman.png), [side-by-side](visual-qa/14-guru-evaluasi-rekaman-side-by-side.png), [overlay](visual-qa/14-guru-evaluasi-rekaman-overlay.png), [diff](visual-qa/14-guru-evaluasi-rekaman-diff.png) |
| 15-guru-menu-lainnya | 2.326 | [halaman](visual-qa/15-guru-menu-lainnya.png), [side-by-side](visual-qa/15-guru-menu-lainnya-side-by-side.png), [overlay](visual-qa/15-guru-menu-lainnya-overlay.png), [diff](visual-qa/15-guru-menu-lainnya-diff.png) |
| 16-guru-profil | 2.272 | [halaman](visual-qa/16-guru-profil.png), [side-by-side](visual-qa/16-guru-profil-side-by-side.png), [overlay](visual-qa/16-guru-profil-overlay.png), [diff](visual-qa/16-guru-profil-diff.png) |
| 17-guru-formulir | 8.396 | [halaman](visual-qa/17-guru-formulir.png), [side-by-side](visual-qa/17-guru-formulir-side-by-side.png), [overlay](visual-qa/17-guru-formulir-overlay.png), [diff](visual-qa/17-guru-formulir-diff.png) |

Contoh refinement dengan baseline valid: 01: 12.859 → 3.902, 02: 4.969 → 2.706, 03: 4.912 → 2.954, 06: 5.873 → 3.490.

MAE memakai skala kanal 0–255; lebih kecil berarti lebih sedikit perbedaan piksel, **bukan persentase fidelity**. [Baseline awal](visual-qa/comparison-before.json) hanya relevan untuk halaman yang sudah dirender benar; beberapa capture guru awal terkena rate limit dan tidak dipakai sebagai klaim peningkatan visual. Pembuka/login/alphabet mempunyai baseline valid.

## Perbedaan yang dipertahankan

| Halaman | Alasan |
|---|---|
| Pembuka/login | Bantuan akun sebenarnya menggantikan tautan demo prototipe; tidak membocorkan kredensial/default demo produksi. |
| Beranda/daftar/kelas/materi | Nama, jumlah baris, materi, status dan hasil berasal dari DB QA hidup yang berisi fixture pengujian; tidak dipalsukan agar sama dengan PNG. Pagination/search diperlukan bila data lebih banyak. |
| Pengerjaan | Bukti adalah tes aktual empat soal, bukan hardcoded latihan kelima/opsi prototype. State/jumlah soal mengikuti snapshot server. |
| Kemajuan | Skor/tanggal aktual; grafik nol bila tidak ada sesi pada tujuh hari tersebut. Durasi elapsed diberi penjelasan, tidak diklaim waktu belajar aktif. Empat indikator berarti aspek yang mempunyai hasil, bukan mastery palsu. |
| Evaluasi | Backend mewajibkan ketepatan/kelancaran 0–100 serta saran; dipertahankan sebagai dua field ringkas, tidak diubah menjadi rubric 1–4 tanpa kontrak pemetaan. |
| Profil | Retensi nonaktif, password siswa melalui guru. Tidak menampilkan klaim penghapusan otomatis 30 hari yang belum disetujui. |
| Formulir | Nama/tingkat/tahun, username/wali, aspek/level, opsi/target dan selected questions mengikuti validasi backend; tidak dibuang agar menyerupai form generik. |

Karena kondisi data dan beberapa field wajib berbeda, equality pixel pada seluruh halaman **belum terpenuhi**. Tidak ada source desain desktop yang menyediakan token/font persis; PNG-only membatasi pembuktian ukuran asal. Bukti ini memperlihatkan tingkat kemiripan aktual dan sisa perbedaannya, bukan klaim pixel-perfect atau gate kesetaraan state yang lulus.
