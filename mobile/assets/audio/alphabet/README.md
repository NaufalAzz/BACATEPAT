# Audio Kenali Huruf — Sofia

Seluruh 26 huruf sudah disetujui melalui review pendengaran pengguna dan aktif.
Pilihan final: C1/M2/X2/Y1 dari Kandidat WAV, E1 dari WAV mentah model. MP3 lokal
di-encode dari sumber WAV persis tersebut; hanya E mendapat gain konstan
−4,12 dB untuk konsistensi volume. Tidak ada regenerasi, trimming atau perubahan
pitch/tempo. 21 huruf lainnya dan 26 contoh kata tetap identik.
Backup 52 aset/katalog dan receipt: `review/letter-endings/20261202T124007728684Z-final-install/`.
`tool/install_final_letters.py` memverifikasi sumber dan menyediakan rollback.
Laporan/review akhir: `review/letter-endings/FINAL-REVIEW.md`.

Paket produksi: 26 nama huruf dan 26 contoh kata, satu voice perempuan **Libra-TTS / Sofia**, locale id-ID, bahasa model `id`. File tetap di `letters/a.mp3–z.mp3` dan `words/a.mp3–z.mp3`; kapital/kecil memakai audio yang sama.

Pengguna menyetujui tujuh sampel B/H/K/W/Buku/Kucing/Hujan dan mengotorisasi generasi serta pemasangan seluruh 52 klip. Paket lengkap belum ditinjau lewat pendengaran; persetujuan sampel tidak ditandai sebagai persetujuan semua MP3 hasil pengolahan.

## Generasi dan volume

- Libra-TTS 0.1.1, model Ekam/Libra-TTS revisi `a29b9e64155bffd08966f180502ca412cb358c92`.
- ONNX CPU, dua thread, batch satu, voice `sofia`, `lang="id"`, seed 0, prosodi default kecuali H dengan instruksi artikulasi yang disetujui; tanpa pemrosesan pitch/tempo.
- Nama huruf dikirim sebagai ejaan Indonesia, bukan karakter kapital mentah. `spokenText` dalam katalog mencatat input persisnya.
- WAV float32 24 kHz asli dipertahankan. Ketujuh referensi yang disetujui diregenerasi dengan PCM identik.
- Satu encoding MP3 mono 24 kHz, **160 kbps aktual** (batas MPEG-2 pada sample rate ini; permintaan 192 kbps awal dipilih encoder sebagai 160 kbps). Penguatan konstan terbatas ±6 dB menyelaraskan volume dengan headroom minimum 3 dB; tanpa kompresor, denoise, fade, atau time stretch. Penguatan aktual −5,68 sampai +5,17 dB; level ujaran terukur sekitar −21,45 dBFS.
- Fingerprint SHA-256 baru ada dalam katalog dan URL web. Playback/preload tetap lokal, maksimal satu audio aktif, tanpa fallback TTS otomatis. Reload aplikasi agar katalog/build baru dimuat.

Script: `tool/generate_sofia_alphabet.py --install`. Lingkungan Python terisolasi memakai `.dart_tool/libra-python` dan `.dart_tool/audio-python`; revisi model yang disetujui harus tersedia di cache lokal. Generator menyiapkan seluruh paket sebelum mengganti file, menolak paket tidak lengkap/checksum salah, serta memulihkan backup apabila pemasangan gagal. Tidak memanggil Edge/Azure/Google.

Backup, WAV mentah/hasil decode, parameter, gain dan hasil audit: `review/sofia-production/20261202T111454740688Z/`. Ringkasan: `review/sofia-production/latest.json`.

## Izin dan validasi

Kode dan model menyatakan Apache-2.0. LICENSE dan NOTICE disertakan. Voice Sofia merupakan profil bawaan; tidak ditemukan perjanjian voice/output terpisah. Hak khusus atas identitas voice dan keluaran tidak dijamin dari lisensi kode/model saja; lihat [DISTRIBUTION.md](DISTRIBUTION.md).

Seluruh 52 MP3 terdecode, checksum benar, tanpa clipping atau lonjakan sampel besar. Z/Zebra memulai ujaran dekat awal file dan ditandai untuk pemeriksaan pendengaran; ini petunjuk review, bukan bukti fonem terpotong. Tes otomatis tidak membuktikan pelafalan atau ketiadaan artefak perseptual.

Review lokal: `python tool/audio_test_server.py`, lalu http://127.0.0.1:8767/tool/alphabet_audio_review.html . Bagian 52 aset produksi membandingkan MP3 aktif, WAV decode yang sesuai, dan backup. UI aplikasi, database, serta player native tidak diubah.
