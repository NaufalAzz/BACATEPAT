# Pemasangan 52 audio Sofia

Pengguna menyetujui tujuh sampel dan mengotorisasi regenerasi/penggantian seluruh paket. Sesi terpasang: `20261202T111454740688Z`; backup 52 MP3 dan katalog lama di `backup/`. Ketujuh referensi audio mentah identik secara PCM dengan sampel yang disetujui; perbandingan memakai data PCM karena WAV float menyimpan timestamp header yang dapat berbeda.

- 26 nama huruf dan 26 contoh kata memakai Libra-TTS 0.1.1, Sofia perempuan, bahasa `id`, seed 0, revisi model `a29b9e64155bffd08966f180502ca412cb358c92`. Pitch/tempo/prosodi default dipertahankan.
- Ejaan nama Indonesia tercatat persis pada `spokenText`, termasuk bé, ha, ka, wé, ki dan eks. Tidak ada inferensi API eksternal saat generasi dari cache atau saat playback.
- WAV asli float32 24 kHz dipertahankan. MP3 mono **160 kbps aktual** dibuat sekali dengan gain konstan terbatas −5,68 sampai +5,17 dB, tanpa filter agresif/kompresor/denoise. Generator awal meminta 192 kbps; encoder memilih 160 kbps untuk MPEG-2 24 kHz. Format aktual diperiksa pada seluruh 52 file dan generator kini menyebut 160 kbps secara eksplisit. Tidak ada encoding ulang untuk perubahan metadata ini. Durasi 0,80–1,36 detik; peak −12,29 sampai −3,71 dBFS; level ujaran −21,45 sampai −21,44 dBFS. Angka RMS tersebut adalah metrik internal untuk menyamakan volume, bukan LUFS terstandar.
- Seluruh 52 MP3 terdecode dan hash cocok dengan katalog, staging dan kedua bundle web. Tidak ada clipping atau lonjakan sampel besar. WAV hasil decode disediakan untuk membandingkan decoder/playback. Z/Zebra memiliki ujaran dekat awal file sehingga mendapat flag `edge-cut-review`; jeda akhir masing-masing 0,40/0,56 detik. Flag onset tidak membuktikan fonem terpotong dan tetap perlu didengarkan.
- Aplikasi menerima profil Sofia/Libra/Indonesia saja. Fingerprint baru diteruskan ke URL playback/preload. Player tunggal, kecepatan 1, pembatalan request lama, replay, dan cleanup dipertahankan. UI utama/database/fitur lain serta kode native tidak diubah.
- Penggantian disiapkan lengkap sebelum pemasangan, setiap file diganti lewat rename dan katalog dipublikasikan terakhir. Backup dipulihkan jika pemasangan gagal. Ini pemulihan kegagalan lokal, bukan transaksi filesystem serentak bagi pengguna yang masih membuka versi lama; reload penuh aplikasi diperlukan.

## Pengujian aktual

104 tes Flutter seluruh suite lulus, termasuk pembacaan 52 klip/fingerprint melalui katalog produksi serta penolakan profil Gadis/English/provider/bahasa/rate yang salah. Analisis statis tidak menemukan masalah. Build aplikasi web dan harness review berhasil. Lima tes pemasangan mencakup mapping, batas gain, penolakan generasi tanpa persetujuan, checksum dan rollback kegagalan tengah pemasangan; empat tes alur alternatif dan lima tes audit/backup/kegagalan layanan juga lulus (14 tes Python).

Log: `../sofia-final-tests.log`, `../sofia-final-analyze.log`, `../sofia-build.log`, `../sofia-review-build.log`, `../sofia-python-tests.log`, `../sofia-alternative-tests.log`, `../sofia-quality-tests.log`. Hasil checksum bundle: `../sofia-bundle-check.json`. Browser: `../sofia-browser.log` dan `../sofia-production-{chrome,edge}.json`.

Chrome dan Edge masing-masing menyelesaikan **104 pemutaran** (52 MP3 produksi lewat pemutar langsung dan kelas produksi) serta **104 decode** (52 MP3 dan 52 WAV). Replay, stop setelah klik cepat, dua pemanggilan serentak, penolakan hash berbeda, kecepatan 1, volume 1 dan cleanup pagehide lulus. Maksimal satu audio aktif; tidak ada network loading failure tercatat. Viewport 390/1280 px alat review tidak overflow. Ini pengujian kelas produksi lewat harness, bukan rekaman loopback keluaran speaker atau uji perangkat fisik.

Tes otomatis tidak membuktikan naturalitas, aksen, kejernihan perseptual atau ketiadaan artefak. Persetujuan tujuh sampel bukan validasi pendengaran seluruh paket; `humanListeningReview` seluruh MP3 final tetap false. Perangkat Android/iOS fisik belum diuji. Review melalui http://127.0.0.1:8767/tool/alphabet_audio_review.html, bagian 52 aset produksi aktif.

## Lisensi dan batas verifikasi

Kode serta LICENSE model menyatakan Apache-2.0; salinan dan NOTICE disertakan dalam aset/bundle. Sofia adalah profil bawaan model, tanpa perjanjian voice terpisah yang ditemukan. Model dasar Qwen3-TTS juga menyatakan Apache-2.0. Tidak ditemukan klausul eksplisit yang menjamin hak voice/output atau menetapkan lisensi MP3 hasil generasi. Paket tidak melabeli keluaran sebagai Apache-2.0 atau domain publik. Rincian serta sumber primer: `assets/audio/alphabet/DISTRIBUTION.md`. Tidak ada biaya layanan atau distribusi/publikasi eksternal yang dilakukan.
