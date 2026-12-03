# Visual Refinement

17/17 PNG asli diperiksa individual. Sumber hanya PNG 1440x1200, README dan manifest; tidak tersedia CSS/source/font desktop yang dapat diekstrak. Arimo lokal tetap digunakan, tidak diklaim sebagai font asal yang dapat dibuktikan dari raster.

Siklus yang dijalankan: capture baseline baru -> comparison individual -> koreksi CSS/komponen -> capture/comparison pertama -> koreksi ilustrasi/chevron/warna kuning -> capture/comparison final. Screenshot diambil dari aplikasi berjalan dengan API QA; referensi tidak dipasang sebagai latar UI.

Palette solid diukur dari piksel datar PNG: siswa bg `#fbf8f0`, tint `#edf6f0`, accent `#176f63`, sidebar `#fcfaf5`; guru bg `#f5f8fc`, tint `#eef4fa`, accent `#315f8f`; paper `#fffefa`. Teks muted sengaja sedikit lebih gelap daripada acuan untuk menutup dua temuan aksesibilitas. Aset logo/nav/avatar/apel/wave/logout tetap aset BACATEPAT existing, bukan gambar generik.

| Referensi | Audit/koreksi | MAE sebelum | MAE sesudah | Bukti |
|---|---|---:|---:|---|
| 01-pembuka | Palette dan panah CTA; orbit/kartu dan komposisi dipertahankan. | 3.9016 | 3.3559 | [side-by-side](visual/01-pembuka-side-by-side.png), [diff](visual/01-pembuka-diff.png) |
| 02-login-siswa | Latar mint/cream tepat dari PNG, badge role bertint, margin headline, placeholder lebih terbaca. | 2.7058 | 1.3860 | [side-by-side](visual/02-login-siswa-side-by-side.png), [diff](visual/02-login-siswa-diff.png) |
| 03-login-guru | Latar biru tepat dari PNG, badge role, margin headline; form dan logo dipertahankan. | 2.9539 | 1.9716 | [side-by-side](visual/03-login-guru-side-by-side.png), [diff](visual/03-login-guru-diff.png) |
| 04-siswa-beranda | Jarak hero/rekomendasi, warna dan indikator dekoratif hero, footer sidebar dan panah. | 6.5881 | 3.1726 | [side-by-side](visual/04-siswa-beranda-side-by-side.png), [diff](visual/04-siswa-beranda-diff.png) |
| 05-siswa-daftar-latihan | Palette, navigasi nonaktif dan panah; filter Kalimat tetap ada sesuai aspek API. | 5.8337 | 5.5281 | [side-by-side](visual/05-siswa-daftar-latihan-side-by-side.png), [diff](visual/05-siswa-daftar-latihan-diff.png) |
| 06-siswa-kenali-huruf | Ukuran/posisi apel asli, tinggi panel, warna filter/gelombang, chevron kembali; fokus keyboard. | 3.4898 | 2.1893 | [side-by-side](visual/06-siswa-kenali-huruf-side-by-side.png), [diff](visual/06-siswa-kenali-huruf-diff.png) |
| 07-siswa-pengerjaan-latihan | Palette, chevron dan label kembali; snapshot/jumlah soal tetap dari server. | 4.2503 | 3.6270 | [side-by-side](visual/07-siswa-pengerjaan-latihan-side-by-side.png), [diff](visual/07-siswa-pengerjaan-latihan-diff.png) |
| 08-siswa-kemajuan | Palette muted dan sidebar; skor, aspek dan grafik aktual tidak dipalsukan. | 4.3974 | 3.9301 | [side-by-side](visual/08-siswa-kemajuan-side-by-side.png), [diff](visual/08-siswa-kemajuan-diff.png) |
| 09-siswa-profil | Heading panel 18px sesuai proporsi acuan, ikon logout asli, footer sidebar dan muted. | 2.1860 | 1.5236 | [side-by-side](visual/09-siswa-profil-side-by-side.png), [diff](visual/09-siswa-profil-diff.png) |
| 10-guru-ringkasan | Warna angka statistik berbeda sesuai acuan, titik aktivitas, spacing sidebar/panah. | 5.8694 | 5.6108 | [side-by-side](visual/10-guru-ringkasan-side-by-side.png), [diff](visual/10-guru-ringkasan-diff.png) |
| 11-guru-data-siswa | Tambah tidak pecah, input fleksibel, filter kelas tanpa wrapping sempit, navigasi/panah. | 7.6602 | 7.3306 | [side-by-side](visual/11-guru-data-siswa-side-by-side.png), [diff](visual/11-guru-data-siswa-diff.png) |
| 12-guru-data-kelas | Tambah kelas full-width, tile kelas tidak menimpa teks, warna tile dan panah. | 14.1125 | 7.6276 | [side-by-side](visual/12-guru-data-kelas-side-by-side.png), [diff](visual/12-guru-data-kelas-diff.png) |
| 13-guru-bank-materi | Tombol action tetap utuh, palette dan navigasi; seluruh aspek API tetap tersedia. | 7.5118 | 7.4275 | [side-by-side](visual/13-guru-bank-materi-side-by-side.png), [diff](visual/13-guru-bank-materi-diff.png) |
| 14-guru-evaluasi-rekaman | Posisi judul dan jarak ke tab/panel dikoreksi; alignment nama tab dan chevron. | 10.6651 | 10.0458 | [side-by-side](visual/14-guru-evaluasi-rekaman-side-by-side.png), [diff](visual/14-guru-evaluasi-rekaman-diff.png) |
| 15-guru-menu-lainnya | Palette, sidebar dan panah; tambahan akses Pendampingan tetap tersedia. | 2.3265 | 2.0119 | [side-by-side](visual/15-guru-menu-lainnya-side-by-side.png), [diff](visual/15-guru-menu-lainnya-diff.png) |
| 16-guru-profil | Heading panel, ikon logout asli, footer sidebar dan muted; retensi tetap Nonaktif. | 2.2722 | 1.9249 | [side-by-side](visual/16-guru-profil-side-by-side.png), [diff](visual/16-guru-profil-diff.png) |
| 17-guru-formulir | Palette, panah kembali dan accessible label; jenis field wajib tetap sesuai API. | 8.3955 | 8.1307 | [side-by-side](visual/17-guru-formulir-side-by-side.png), [diff](visual/17-guru-formulir-diff.png) |

MAE rerata 17 halaman: **5,5953 -> 4,5173**; turun di **17/17**. Skala kanal 0-255, bukan persentase fidelity. Screenshot baseline/akhir memakai viewport dan fixture/state API yang sama satu sama lain. Halaman panjang disimpan full-page; comparison memakai crop 1440x1200 sesuai referensi. Overlay juga tersedia pada `visual/*-overlay.png`. [Contact sheet](visual/contact-sheet.png), [angka mentah](comparison.json), [capture sebelum](before/), [capture akhir](after/).

## Sisa perbedaan dan batas kesetaraan state

- Beranda/daftar/siswa/kelas/materi: nama, jumlah baris, status dan urutan berdasarkan DB QA hidup. Referensi memuat contoh 3 kelas/4 siswa; QA memuat 19 kelas dan fixture lain. Menghapus/menyembunyikan data atau memasukkan daftar fiktif demi pixel equality tidak dilakukan.
- 07: snapshot diagnostik empat soal dengan jawaban tersimpan berbeda dari referensi latihan kedua dari lima soal sebelum memilih jawaban. Before/after tetap memakai snapshot yang sama. Tidak mengklaim gate state yang identik dengan prototipe.
- Kemajuan: skor/tanggal dan durasi sesi aktual. Tidak menampilkan streak, mastery atau bar chart palsu untuk meniru nilai referensi. Penjelasan durasi dan tautan hasil tetap ada.
- Evaluasi: dua nilai 0-100 dan saran wajib API dipertahankan, berbeda dari rubric empat pilihan prototipe. Tab berasal dari rekaman aktual dan nama lengkap dapat lebih panjang.
- Profil: retensi nonaktif, bantuan reset siswa dan Ubah profil guru mengikuti fungsi/keamanan existing. Tidak menampilkan klaim penghapusan 30 hari aktif. Akun demo publik diganti bantuan akun yang sebenarnya.
- Formulir kelas: nama, tingkat, tahun ajaran wajib API; field terakhir input tahun alih-alih textarea keterangan generik. Tinggi form berbeda karena kontrak field, tidak ditambah ruang kosong semata untuk memanipulasi diff.
- Warna muted lebih gelap untuk AA teks normal; antialiasing/font raster dan beberapa glyph juga tidak identik. Arimo tetap sesuai instruksi freeze; tidak mengganti font berdasarkan tebakan.

Tidak mengklaim pixel-perfect. Perbedaan geometri yang terbukti dapat diperbaiki di atas sudah dikoreksi; sisanya terutama data/state/kontrak fungsional dan aksesibilitas yang harus dipertahankan. Equality screenshot penuh belum tercapai.

## Anti-slop selama implementasi

Arah visual tetap 17 referensi; tidak membuat desain alternatif, ilustrasi generik, font baru atau dependency baru. Radius, shadow dan komposisi existing dipertahankan. Koreksi warna mengikuti piksel referensi, sementara perubahan muted mempunyai tujuan keterbacaan yang terukur. Keyboard, focus, pressed, loading/error, reduced motion dan viewport diuji pada rendering aktual. Tidak menjalankan workflow statis/placeholder yang bertentangan dengan aplikasi fungsional existing.


## Delivery gate perubahan terlingkup

Gate ini berlaku pada refinement yang dikerjakan, bukan sertifikasi seluruh produk atau pengujian yang SKIP.

- R-03 PASS: matrix geometri Chrome/Edge dan inspeksi 17 screenshot final; nama kelas tidak lagi keluar dari tile.
- R-17/R-18/R-36/R-38 PASS: tidak menambah statistik/testimonial/klaim produk; nilai tetap respons API QA, MAE dan hasil tes berasal dari artefak aktual.
- R-23/R-24/R-37 PASS: arah ditetapkan oleh 17 acuan pengguna; logo/ilustrasi existing dipakai; daftar 31 route tidak berubah.
- R-25 PASS pada dua temuan yang ditugaskan: delapan pasangan warna di contrast.json memenuhi 4,5:1; tidak memperluas klaim ke semua warna aplikasi.
- R-26/R-27/R-32/R-39 PASS pada kontrol terdampak: skip/filter/audio/dialog berjalan, focus dan nama aksesibel diperiksa, recording serta error/recovery aktual teruji.
- R-33/R-35/R-40 PASS: perubahan berada pada source yang dibuild, bukan patch runtime untuk tampilan produksi; build/log tersedia, tanpa dependency render pihak ketiga atau angka performa rekaan.
- Purpose gate PASS: shadow tombol menandai aksi sesuai referensi; panah menunjukkan perpindahan; badge membedakan role/status; empat dash dekoratif hero meniru acuan. Tidak menambah pola visual lain.
- Liveliness gate PASS sesuai acuan: ENERGY 2, RHYTHM 2, MOTION 1 sebagai pembacaan desain, tidak dipakai untuk mengimprovisasi layout. Huruf/hero menjadi fokus, ruang memisahkan kelompok, mint/biru dan aksen kuning/oranye mempertahankan identitas.
- C-1/C-2/C-3/C-4/C-5 dan consistency locks PASS dalam scope: koreksi punya bukti perbedaan, komponen reusable tetap sama, state/data tidak direkayasa, viewport/keyboard/reduced motion diuji. Batas manual/AA menyeluruh tetap tercatat di ACCESSIBILITY-RESULTS.md.
