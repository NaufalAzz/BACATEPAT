# Hasil investigasi kualitas audio

Tanggal: 2 Desember 2026. UI utama, database, serta modul lain tidak diubah.

## Temuan dan tindakan

- Mapping tampilan Be/Ha/We/Ka sudah benar, tetapi generator sebelumnya mengirim
  token pendek `be.`, `ha.`, `we.`, `ka.` pada rate -10% untuk semua klip. Input
  tersebut belum pernah disahkan lewat pendengaran; nama pendek/tanda baca dapat
  ditafsirkan berbeda oleh model. Ini diperbaiki menjadi kandidat bé/ha/wé/ka,
  tanpa titik, pada rate netral 0%. Dua ejaan per huruf dan tiga rate menghasilkan
  24 sampel. Pilihan aktif masih sementara, bukan pengesahan naturalitas.
- Seluruh 52 sumber valid MP3 mono 24 kHz, sebelumnya 48 kbps. Tidak ditemukan
  kegagalan decode, sampel clipping, atau lompatan PCM besar menurut ambang audit.
  Banyak klip memiliki jeda akhir sekitar 1–1,3 detik. Level ucapan Z/Zebra sangat
  rendah (sekitar -40 dBFS). Angka ini tidak membuktikan ketiadaan noise atau
  distorsi perseptual, dan tidak membenarkan klaim bahwa suara TV rusak selesai.
- Hanya B/H/W/K diganti. Padding ucapan dipertahankan 140/180 ms, gain linear
  dibatasi ±6 dB dengan headroom -3 dB, dan hasil di-encode 128 kbps mono 24 kHz.
  Empat klip kini berdurasi 0,70–0,92 detik, jeda akhir 0,17–0,20 detik, RMS total
  sekitar -25 dBFS. Tidak ada denoise, compressor, pitch shift, atau time-stretch.
  Re-encoding tidak memulihkan informasi yang hilang pada audio sumber.
- Hash membuktikan 48 klip lain tidak berubah. Cadangan lengkap 52 MP3 dan katalog
  asli ada di `20261202T083552912173Z/backup/`, diperiksa terhadap hash katalog.
- Player web memakai HTMLAudio tanpa pengubahan rate atau volume. Uji produksi
  menunjukkan playbackRate=1, volume=1, maksimum satu audio aktif, serta cleanup
  setelah replay cepat. Audit kode native tidak menemukan transformasi audio:
  Android memakai MediaPlayer dan iOS AVAudioPlayer. Perangkat fisik tidak diuji.
- Chrome dan Edge masing-masing menyelesaikan delapan playback B/H/W/K melalui
  MP3 langsung dan kelas WebAlphabetPlayer produksi. Semua 52 klip di-decode oleh
  browser; selisih RMS terhadap FFmpeg maksimum 0,005 dB. Ini pembandingan numerik
  dan transport, bukan rekaman speaker atau validasi pendengaran manusia.

## Kendala yang tersisa

Percobaan membuat kandidat Z/Zebra dihentikan karena daftar voice Edge mengembalikan
HTTP 503 Service Unavailable. Tidak ada retry, penggantian endpoint/provider,
atau upaya melewati pembatasan. Kedua aset tetap utuh. Alur kegagalan ini diuji
dengan mock 503: tidak ada synthesis lanjutan atau perubahan katalog/manifest.

Seluruh 24 sampel B/H/W/K perlu didengarkan untuk memilih input dan rate terbaik,
terutama memastikan K tidak berbunyi "Ka a". Seluruh 52 klip tetap perlu review
noise, suara robotik, suku kata tambahan, serta awal/akhir terpotong. Dua klip
Z/Zebra memerlukan tindak lanjut level suara; 48 klip lama masih memiliki flag
jeda panjang. Tidak semua flag berarti klip harus diregenerasi. Penyebab seluruh
keluhan distorsi TV belum dapat dipastikan tanpa pembandingan pendengaran pada
perangkat pengguna. `humanListeningReview` tetap false.

## Verifikasi

- 102 tes regresi Flutter lulus.
- 10 tes generator Edge/Azure dan 5 tes audit/pemrosesan/kegagalan layanan lulus.
- Analyzer bersih; build aplikasi utama dan build alat review berhasil.
- Chrome/Edge: 8/8 playback langsung/produksi per browser, replay cepat berhenti,
  52 pembandingan decoder, tidak ada overflow pada viewport 390 dan 1280 px.
- Screenshot alat review desktop/mobile diperiksa. Tidak ada validasi telinga
  otomatis, pengujian speaker/headphone fisik, atau pengujian mobile fisik.
- Fetch decoder Edge sempat gagal pada server pengujian lokal. Setelah logging
  server dibuat senyap dan server direstart, dua pengulangan probe lulus. Sebab
  kegagalan fetch awal tidak dipastikan; tidak dicatat sebagai bug aset/player.

## File utama

`tool/alphabet_pronunciation.py`, generator Edge/Azure, `repair_alphabet_audio.py`,
`audit_alphabet_quality.py`, `validate_alphabet_audio.py`, katalog audio Dart,
empat MP3 huruf dan `catalog.json`, tes Python, HTML review, bridge Dart yang
memakai player produksi, server/probe review, serta dokumentasi/hasil audit.

Lihat README.md untuk membuka alat review. Setelah rebuild aplikasi utama,
lakukan hard refresh (Ctrl+F5) sebelum menilai aset agar halaman/preload lama
tidak dipakai. Hak distribusi publik audio Edge tetap belum terverifikasi.
