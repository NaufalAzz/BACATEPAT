# Akhir pengucapan huruf — tahap sampel

**Pembaruan:** review kini tersedia untuk seluruh A–Z. Lima kandidat yang
disetujui (A/B/H/K/W, H memakai instruksi artikulasi) telah dipasang; 21 kandidat
lain menunggu persetujuan. Lihat [hasil penerapan A–Z](ALL-26.md).
Bagian di bawah merupakan riwayat tahap enam sampel awal.

**Produksi belum diganti.** Seluruh 52 checksum MP3 dan katalog tetap sama, termasuk 26 contoh kata yang tidak disentuh. Backup di `20261202T113631463303Z/backup/`; metadata kandidat di `latest.json`.

## Audit dan batas kesimpulan

Seluruh 26 huruf dibandingkan antara WAV mentah model dan decode MP3 produksi, setelah membalik penguatan konstan agar analisis setara. Audit mencatat energi, autocorrelation/periodisitas, rasio frekuensi tinggi, spectral flatness, dan bagian akhir nonperiodik. Waveform/spectrogram tersedia di `waveforms.html`.

Pada A/B/H/K/W, bagian akhir nonperiodik sudah ada di WAV mentah dan berlanjut tanpa celah tenang yang terdeteksi setelah vokal. Ini mendukung perbaikan pada sintesis, bukan menganggap player/MP3 sebagai satu-satunya penyebab. Analisis akustik tidak dapat membuktikan bahwa setiap pelepasan vokal tersebut merupakan fonem /h/ yang salah. Huruf dengan konsonan akhir sah, seperti Ef/Es/Eks/Zet, tidak boleh dipotong berdasarkan kehilangan periodisitas saja.

Input lama adalah `a.`, `bé.`, `ha.`, `ka.`, `wé.`. Frontend bahasa `id` mempertahankan ejaan tersebut dan tidak menambah karakter h/ah; lexicon/pengejaan Inggris frontend tidak aktif. Semua inferensi memakai Sofia, bahasa id, seed 0 dan revisi model yang sama. Batas panjang generasi tidak menjelaskan ekor ini: keluaran jauh lebih pendek dari cap inferensi. Fungsi penghentian silence bawaan model membutuhkan jeda 3,5 detik dan tidak memangkas klip pendek ini. Penguatan linear tidak membentuk fonem baru.

Titik akhir adalah variabel prosodi yang diuji, **belum terbukti sebagai akar tunggal**. Lima kandidat menghapus titik saja, tanpa perubahan sampling/pitch/tempo atau pemotongan. H tanpa titik justru memiliki bagian nonperiodik lebih panjang, sehingga tidak dianggap membaik. Satu sampel H tambahan memakai instruksi model yang terlatih `clear and informative`; identitas voice tetap Sofia, tetapi pengaruh instruksi terhadap prosodi/karakter perlu dinilai pengguna. Tidak ada sweep provider, rate atau pitch.

| Kandidat | Nonperiodik sebelum → sesudah |
|---|---:|
| A tanpa titik | 220 → 155 ms |
| B tanpa titik | 255 → 30 ms |
| H tanpa titik | 180 → 260 ms |
| K tanpa titik | 215 → 125 ms |
| W tanpa titik | 160 → 75 ms |
| H, instruksi artikulasi | 180 → 100 ms |

Nilai menggunakan frame 30 ms/hop 5 ms, ambang energi adaptif dan periodisitas >0,65. Nilai bukan durasi fonem yang divalidasi, serta bisa meliputi pelepasan vokal sah. Metrik yang lebih kecil bukan jaminan pelafalan lebih benar.

## Tidak ada trimming yang dipaksakan

Deteksi hanya boleh mengusulkan batas potong jika ada celah energi rendah yang memisahkan ujaran periodik dari bagian berikutnya. Lima sumber tidak memenuhi syarat tersebut. Karena itu **tidak ada trimming, fade, denoise atau pemendekan vokal yang diterapkan**. Gain konstan untuk volume mengikuti mekanisme produksi; MP3 160 kbps dibuat sekali dari WAV baru. WAV mentah serta decode kandidat dipertahankan untuk membandingkan sumber dan encoder.

## Review

Buka http://127.0.0.1:8767/tool/alphabet_audio_review.html . Bagian paling atas menampilkan sebelum/sesudah, WAV mentah, kandidat MP3/WAV, dan grafik dengan skala waktu setara. Garis periodisitas adalah petunjuk analisis, bukan instruksi memotong. Dengarkan apakah bunyi h/ah berkurang, vokal tetap utuh, nama diucapkan sekali, serta timbre/pitch/tempo Sofia masih sesuai. Kedua varian H harus dibandingkan; tidak ada pemenang otomatis.

Persetujuan disimpan bersama fingerprint file dan tidak memasang aset. Pengguna perlu menyetujui sampel sebelum penggantian produksi. Tidak ada generator 26 kata yang dipanggil; mengganti produksi atau 26 huruf lain belum diotorisasi pada tahap ini.

Script: `audit_letter_endings.py`, `review_letter_endings.py`, `plot_letter_endings.py` dalam `tool/`. NumPy/soundfile/FFmpeg/model memakai lingkungan tool existing. Matplotlib dipasang terisolasi di `.dart_tool/audio-plot-python`; tidak ada dependency aplikasi atau bobot model baru.

## Pengujian

Lima tes Python lulus: penolakan potong pada vokal/ekor menyatu, batas celah terpisah, kasus tanpa voicing, deteksi sinyal uji tanpa menyebut fonem, serta preservasi seluruh aset/katalog dan fingerprint kandidat. Build harness web berhasil dan analisis Flutter tidak menemukan masalah. Chrome/Edge masing-masing menyelesaikan 60 pemutaran (sebelum MP3/WAV mentah dan kandidat MP3/WAV/WAV mentah lewat dua pemutar), 12 decode, replay/stop/konkurensi/hash/penolakan persetujuan kosong/cleanup. Maksimal satu audio aktif. Laporan: `../letter-ending-browser.log`, `../letter-ending-edge-recheck.log`, `../letter-endings-{chrome,edge}.json`.

Pada putaran Edge awal ada satu penolakan koneksi saat memuat JSON arsip lama, meskipun semua kandidat terputar. Backlog server review lokal dinaikkan tanpa menambah thread untuk menampung burst request halaman/grafik; uji ulang Edge kembali lulus 60 pemutaran/12 decode dan tidak mencatat network loading failure. Perubahan hanya pada server alat review, bukan server/backend aplikasi.

Tes playback tidak menilai naturalitas. UI utama, database, player produksi dan seluruh fitur aplikasi tidak diubah; tidak ada pengujian perangkat mobile fisik atau pengulangan seluruh suite Flutter yang diklaim karena perubahan aplikasi hanya berada pada harness review.
