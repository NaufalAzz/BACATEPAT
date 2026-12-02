# Review kualitas suara

Cadangan lengkap 52 MP3 dan katalog sebelum perbaikan berada dalam folder bertanggal
di sini (`backup/`). `latest.json` menunjuk sampel lama, 24 kandidat pembanding,
parameter pemrosesan, dan empat pilihan aktif sementara. Tidak ada penilaian
pelafalan/naturalitas otomatis yang ditandai lulus.

Jalankan dari folder `mobile`:

```powershell
flutter build web --target tool/audio_review_player.dart --base-href /build/audio-review/ --output build/audio-review --no-wasm-dry-run
python tool/audio_test_server.py
```

Buka http://127.0.0.1:8767/tool/alphabet_audio_review.html.

Halaman ini terpisah dari UI utama. Bandingkan semua klip dengan headphone dan
volume perangkat yang sama melalui **MP3 langsung** dan **Player aplikasi**.
Player aplikasi menjalankan `WebAlphabetPlayer` produksi, bukan replika player.
Bandingkan pula rekaman mentah dan versi yang diproses pada rate 0%, -5%, -10%.
Tandai klip bermasalah, tulis ejaan/rate pilihan di catatan, dan unduh JSON hasil
review. Catatan disimpan lokal dalam browser; tidak dikirim ke server luar.

Periksa khusus B=Be, H=Ha, W=We, K=Ka: tidak boleh ada nama huruf Inggris,
vokal/suku kata tambahan, atau bunyi sesudah kata. Kandidat aktif sementara
adalah bé/ha/wé/ka pada rate 0%, bukan hasil persetujuan pendengaran.

Periksa juga seluruh kata dan huruf lain untuk bunyi robotik, pecah, desis,
klik digital, awal/akhir terpotong, atau level terlalu pelan. Klip yang belum
diidentifikasi bermasalah tidak diregenerasi, agar 48 aset lainnya tetap utuh.
Audit menemukan jeda akhir panjang pada banyak klip lama serta level rendah
pada sebagian klip; flag ini merupakan petunjuk review, bukan bukti distorsi.

Pemrosesan empat kandidat hanya memangkas jeda di luar ucapan dengan padding
140/180 ms dan memakai gain linear maksimum ±6 dB dengan headroom -3 dB.
Encoding keluaran MP3 mono 24 kHz/128 kbps. Tidak ada denoise, kompresor,
perubahan pitch, atau time-stretch saat playback. Re-encoding bitrate lebih
tinggi tidak memulihkan informasi yang sudah hilang dari sumber layanan.

Audit PCM dan pembandingan decoder tidak merekam speaker, driver perangkat,
atau penilaian telinga. Jika gangguan hanya muncul pada satu browser/perangkat,
catat browser, perangkat audio, dan apakah MP3 langsung juga bermasalah.
Hak distribusi publik Edge TTS tetap belum terverifikasi; lihat
`assets/audio/alphabet/README.md`. Tidak ada layanan berbayar ditambahkan.

Hasil pengujian aktual dan kendala HTTP 503 kandidat Z/Zebra dicatat di RESULTS.md.
Generator berhenti pada kegagalan layanan tersebut; tidak ada percobaan ulang
otomatis atau penggantian provider.
