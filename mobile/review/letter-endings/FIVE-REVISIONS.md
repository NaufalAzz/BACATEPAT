# Review C/E/M/X/Y

**Selesai:** pilihan pengguna sudah dipasang. Status terkini dan pengujian ada
di [FINAL-INSTALL.md](FINAL-INSTALL.md). Catatan berikut adalah arsip pembuatan kandidat.

21 huruf yang disetujui pengguna aktif di produksi: 16 kandidat dipasang persis,
A/B/H/K/W dipertahankan byte-identik. Tidak ada regenerasi 21 huruf ini maupun
26 contoh kata. C/E/M/X/Y produksi tetap utuh sambil menunggu persetujuan baru.

Backup sebelum pemasangan dan receipt checksum:
`20261202T121443792225Z-approval/`. Kandidat, backup 52 file setelah pemasangan,
WAV mentah/decode, grafik, input dan metadata:
`20261202T121454839217Z-revisions/`; indeks `revisions-latest.json`.

Tiga percobaan per huruf: ejaan Indonesia tanpa titik dan instruksi model yang
berbeda sesuai masalah artikulasi/prosodi. Sofia, bahasa `id`, seed 0, model
revisi tetap. Tidak ada trimming, filter, pitch/tempo processing atau fallback.
Gain konstan terbatas, MP3 mono 24 kHz 160 kbps. Kandidat M `em` dengan
`clear and informative` hanya 0,16 detik, ditahan dan tidak diulang. Ada 14 MP3
untuk review: C/E/X/Y masing-masing tiga; M dua. Angka ini bukan persetujuan
pelafalan. Dugaan durasi/ujaran pendek M perlu didengarkan, bukan didiagnosis
sebagai phoneme tertentu dari durasi saja.

Review: http://127.0.0.1:8767/tool/alphabet_audio_review.html . Kelima huruf di
bagian teratas; setiap kandidat membandingkan produksi, MP3, WAV decode dan
WAV mentah. Penilaian tersimpan lokal dan dapat diekspor, terikat hash kandidat;
tidak memasang file secara otomatis. Jalankan server dengan
`python tool/audio_test_server.py` dari `mobile` bila belum aktif.

Hasil aktual: 20 tes Python terkait dan 13 tes Flutter lulus; build web berhasil.
52 MP3 produksi terdecode dan checksum seluruh aset dalam bundle cocok.
14 kandidat tanpa clipping/lonjakan besar terukur; RMS aktif −21,45–−21,44 dBFS.
Chrome dan Edge masing-masing 44 pemutaran (28 langsung/player untuk kandidat,
16 aset produksi baru melalui player), 28 decode MP3/WAV; replay, klik cepat,
single playback, hash mismatch dan cleanup lulus. Tidak ada network error.
Review desktop 1280/mobile 390 px tanpa overflow. Perangkat mobile fisik tidak
diuji. Tes otomatis tidak membuktikan pelafalan, naturalitas atau ketiadaan
artefak perseptual. Hasil baru tetap membutuhkan pendengaran pengguna.

Laporan: `../five-letter-revision-verification.json`,
`../letter-revisions-{chrome,edge}.json`, `../five-letter-*-tests.log`,
`../five-letter-build.log`. UI utama, database, player dan fitur lain tidak diubah.
