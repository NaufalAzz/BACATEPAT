# A–Z: penerapan per huruf dan persetujuan

**Pembaruan terbaru:** seluruh 26 huruf telah disetujui dan aktif.
Lihat [FINAL-INSTALL.md](FINAL-INSTALL.md). Catatan berikut adalah arsip tahap
pemasangan lima huruf awal, bukan status produksi terkini.

**Terpasang: A/B/H/K/W. Review tersedia untuk seluruh 26 huruf; 21 kandidat baru belum dipasang.** Pengguna mengonfirmasi H dengan instruksi `clear and informative`; empat huruf lainnya memakai sampel tanpa titik yang disetujui. Lima MP3 disalin persis dari kandidat yang disetujui, tanpa regenerasi atau pengolahan tambahan.

Paket: `20261202T115213022994Z/`; backup seluruh 52 MP3 dan katalog di `backup/`, grafik sebelum/sesudah setiap huruf di folder yang sama. `latest.json` mencatat konfigurasi, alasan, hash, status persetujuan dan daftar yang terpasang.

- Sofia, bahasa `id`, seed 0 dan revisi model tetap. H memakai instruksi artikulasi yang dipilih; huruf lain mempertahankan prosodi default dengan input tanpa titik.
- Setiap huruf mendapat rencana sesuai jenis akhir pengucapannya. Ef/Es/Eks mempertahankan frikatif, Zet mempertahankan /t/, dan El/Em/En/Er mempertahankan sonoran. Bagian tidak periodik pada kelompok ini tidak otomatis dinilai cacat atau dipendekkan.
- Tidak ada trimming, fade, denoise, perubahan pitch atau time stretch. Kandidat baru memakai gain konstan terbatas yang sama untuk volume, satu encoding MP3 160 kbps dari WAV 24 kHz.
- Untuk 21 kandidat baru, konfigurasi ini merupakan usulan berdasarkan sampel yang disetujui, **bukan klaim bahwa semuanya sudah paling baik**. D/E/G mendapat flag peningkatan bagian nonperiodik dan perlu didengarkan khusus. Flag tidak menentukan fonem benar/salah.
- Hanya file dengan ID, konfigurasi dan checksum persis sama dengan sumber persetujuan yang dapat dipasang. Mengubah status calon baru menjadi approved dalam manifest saja ditolak. Installer menolak checksum berubah, menyiapkan backup dan memulihkan file/katalog bila pemasangan gagal.
- Tepat lima fingerprint produksi berubah. Seluruh 26 audio kata dan metadata per katanya identik; 21 huruf produksi lainnya juga identik. Playback lokal dan single playback tidak diubah.

## Review

http://127.0.0.1:8767/tool/alphabet_audio_review.html menampilkan sebelum/sesudah A–Z, WAV mentah/decode, grafik dan status terpasang/pending. Lima persetujuan yang telah diterapkan ditampilkan sebagai status; 21 huruf lain memiliki formulir review dan ekspor JSON yang terikat hash. Persetujuan pada alat review tidak otomatis memasang file.

Dengarkan setiap kandidat baru: nama sekali, tidak ada h/ah berlebih, vokal/konsonan sah tetap utuh, kejernihan serta karakter Sofia sesuai. D/E/G tidak direkomendasikan secara otomatis hanya karena memakai metode yang sama. Penggantian 21 huruf lainnya menunggu persetujuan pendengaran per kandidat. Reload penuh aplikasi untuk memuat katalog produksi dan fingerprint lima huruf terbaru.

## Pengujian terkait

Lima tes installer lulus, mencakup penggantian tepat lima file, preservasi kata/huruf pending, penolakan persetujuan baru yang tidak dikenal, file diubah, rollback kegagalan tengah pemasangan dan rencana konsonan akhir. Lima tes akustik/arsip dan satu tes kompatibilitas status persetujuan juga lulus (11 tes Python). Tiga belas tes Flutter modul audio lulus, termasuk pemuatan seluruh 52 klip/fingerprint. Build aplikasi web berhasil. Validasi FFmpeg seluruh 52 MP3 dan hash katalog lulus.

Chrome dan Edge masing-masing lulus **104 pemutaran** (sebelum/sesudah 26 huruf lewat pemutar langsung/kelas produksi) dan **52 decode** (26 kandidat MP3 dan WAV). Replay, klik cepat, konkurensi, hash dan cleanup lulus, maksimal satu audio aktif. Laporan: `../letter-ending-all-browser.log`, `../letter-endings-{chrome,edge}.json`. Pengujian tersebut bukan validasi naturalitas/pelafalan. Seluruh suite Flutter dan pengujian di luar audio tidak diulang; perangkat mobile fisik tidak diuji.

Script: `tool/extend_letter_endings.py` menyiapkan paket; `--install-approved` memasang hanya lima fingerprint yang sudah disetujui dalam percakapan ini. Jangan menganggap status/hasil otomatis sebagai persetujuan 21 kandidat baru. UI utama, database, source player, dan fitur lain tidak berubah.
