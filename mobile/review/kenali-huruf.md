# Kenali Huruf: redesign

Siswa > Latihan > Kenali Huruf, route `/siswa/latihan/kenali-huruf` (S11).
Shell, filter 26/5/21, pemilihan kartu, posisi, navigasi, replay, kembali,
penjagaan identitas dan penghentian audio saat keluar tetap dipakai. Redesign
tidak mengubah halaman lain, skor, rekomendasi, database atau API pembelajaran.

## Desain

Anti-slop during mengikuti brief terbaru: ENERGY 3 / RHYTHM 2 / MOTION 2.
Panggung huruf menjadi fokus; kapital dan kecil mempunyai label terpisah.
Ukuran font utama 80–120 pada mobile dan 120–180 pada desktop, dengan reflow
vertikal saat teks diperbesar. Font Andika khusus glyph; NunitoSans tetap pada
antarmuka. Andika dirancang untuk literasi dan bentuk huruf yang mudah dikenali:
https://software.sil.org/andika/design/. Aset Regular/Bold diambil tanpa modifikasi
dari https://github.com/google/fonts/tree/main/ofl/andika; lisensi disertakan.

Palet teal/krem existing dengan mint, peach, biru lembut dan kuning membantu
membedakan pilihan. Ilustrasi contoh kata dibuat sebagai 26 gambar vektor Canvas,
bukan emoji atau aset jaringan. Panel panggung membulat mengelompokkan huruf dan
suara; pita alfabet dibagi menjadi kelompok pendek agar mudah dipindai.

Hover/press memberi feedback skala, kurva easeOutBack memberi bounce singkat,
entrance bertahap berhenti setelah 650 ms, transisi huruf memakai fade/scale,
dan gelombang hanya bergerak ketika audio berbunyi. Semua gerakan nonesensial
berhenti pada disableAnimations. Fokus kontras, label semantik, tanda cek pilihan,
keyboard, target >=48 px, dan teks 200% tetap tersedia.

## File fitur

- `lib/features/student/alphabet/alphabet_page.dart`: komposisi dan state halaman.
- `alphabet_widgets.dart`: tombol, palet, entrance dan gelombang.
- `alphabet_illustration.dart`: ilustrasi vektor 26 contoh kata.
- `alphabet_data.dart`: nama, contoh, kategori, path MP3 a–z.
- `alphabet_audio_controller.dart`: prioritas MP3, fallback, antrean dan cleanup.
- `audio/alphabet_audio_catalog.dart`: gerbang metadata review dan aset.
- `audio/local_player_web.dart`: HTML Audio dari bundle Flutter.
- `audio/local_player_native.dart`: MethodChannel Android/iOS; desktop native fallback.
- `android/.../MainActivity.kt` dan `ios/Runner/AppDelegate.swift`: pemutar native.
- `assets/audio/alphabet/catalog.json`: metadata review; pubspec mendaftarkan aset.
- `assets/fonts/Andika-*`: font dan lisensi; digunakan hanya oleh fitur ini.
- Tes alphabet_test, alphabet_local_audio_test, alphabet_screenshot_test.
- `question_speech_engine.dart`: kontrak bersama dan TTS native Indonesia.
- `question_audio_button.dart`: state, callback per permintaan dan lifecycle soal.
- `audio/speech_factory_web.dart`: Web Speech API dan async pemilihan voice.
- `audio/playback_failure.dart`: detail kode kesalahan pemutaran.
- `tool/generate_alphabet_audio.py`, `validate_alphabet_audio.py`: generator dan validasi MP3.
- `tool/probe_audio_browsers.py`, `audio_probe.html`, `audio_test_server.py`: probe browser lokal.
- Tes question_audio_button_test dan audio_browser_test.

## Status audio

**52 MP3 sintetis bawaan tersedia: 26 nama huruf dan 26 contoh kata.**
26 nama huruf kini dihasilkan sekali melalui edge-tts `id-ID-GadisNeural`,
tempo -15%, pitch +0Hz. Contoh kata tetap menggunakan 26 aset eSpeak Indonesia
sebelumnya. Review pendengaran pengajar belum dilakukan.
Tidak ada API berbayar, audio dummy, atau layanan eksternal saat memutar MP3.

Urutan sumber Kenali Huruf: rekaman pengajar berizin dan ditinjau, lalu MP3
bawaan. Kegagalan seluruh sumber lokal menampilkan error dan opsi ulangi;
fallback browser TTS otomatis dinonaktifkan. Preload web dibatasi tiga huruf
terdekat tanpa autoplay. Generator neural memvalidasi unduhan sebelum mengganti
26 aset dan mempertahankan contoh kata. Script serta petunjuk regenerasi ada di
`tool/generate_neural_alphabet.py` dan `assets/audio/alphabet/README.md`.

TTS modul soal lainnya tetap memakai Indonesia (`id-ID` atau `id`). Browser
menunggu `voiceschanged` maksimal
tiga detik dan memilih voice Indonesia secara eksplisit. Voice Inggris ditolak.
Kode `SpeechSynthesisErrorEvent.error`, DOMException, dan error pemutar native
dipertahankan. Web memakai Web Speech API langsung untuk menghindari plugin
yang mencetak objek error dan tidak menunggu voice tersedia.

Penyebab awal: aset MP3 kosong, katalog menolak seluruh rekaman yang belum
ditinjau, pengecekan voice terlalu awal, callback membuang detail error, dan
tombol soal menandai playing setelah callback error/completion. Ini diperbaiki
pada katalog, controller, engine dan tombol soal bersama. Latihan/diagnostik
suku kata, kata, dan kalimat menerima perbaikan TTS dan cleanup yang sama.
Instruksi dinamis di modul tersebut tetap membutuhkan voice Indonesia perangkat.
Menu ulasan audio guru dan pengiriman bacaan di Flutter masih simulasi. API
memiliki endpoint unggah rekaman siswa yang terpisah, bergantung pada FFprobe;
binary FFprobe tidak ditemukan pada PATH host uji. Endpoint unggahan tersebut
tidak diuji dan tidak dipakai sebagai sumber rekaman pengajar.

Antrean membatalkan permintaan yang tersalip;
callback lama diabaikan. Replay, filter, route tertutup, background dan dispose
menghentikan pemutar. Watchdog menangani callback pemutaran yang tidak kembali.
Tidak ada autoplay sebelum interaksi. Tidak ada dependency Dart baru.

Panduan penyediaan dan review A–Z: `assets/audio/alphabet/README.md`.
Nama tertulis mengikuti brief, termasuk Ki, Ve, Eks, Ye, Zet. Pemeriksaan otomatis
katalog tidak memvalidasi bunyi rekaman; dibutuhkan review penutur Indonesia.

`review/audio-asset-validation.json` memuat hasil decode FFmpeg, checksum dan
sinyal PCM untuk 52 file. `audio-chrome-playback.json` dan
`audio-edge-playback.json` merekam 52/52 pemutaran sampai selesai pada masing-masing
browser, sesudah klik pengguna, tanpa autoplay. Perangkat uji tidak mempunyai
voice Indonesia. Pemutaran fisik Android/iOS dan pelafalan oleh pengajar belum diuji.

## Bukti pemeriksaan

- Semua 26 pilihan: contoh, ilustrasi, nama, tanda aktif dan replay sesuai.
- Filter: jumlah 26/5/21, pilihan valid dipertahankan, navigasi mengikuti filter.
- Batas awal/akhir nonaktif, posisi benar, kembali memulihkan halaman Latihan.
- Keyboard Tab/Space/Enter, target sentuh dan kontras teks/pastel diperiksa.
- Layout 320/390/768/1280 dan teks 200% tidak overflow.
- Ukuran/font glyph dan label kapital/kecil diperiksa pada mobile/desktop.
- Gelombang bergerak saat bermain dan diam pada reduced motion.
- Jalur MP3 seluruh 26 huruf diuji menggunakan fake transport, bukan rekaman palsu.
- Replay, klik cepat, stale callback, error decoding, fallback dan cleanup diuji.
- Screenshot panggung dan pita alfabet pada 390/1280 dibuka dan ditinjau.

Screenshot berasal dari render Flutter widget test dengan font aset nyata,
bukan rekaman perangkat fisik. Pengujian awal paralel kehabisan memori; pengujian
lanjutan dijalankan berurutan dengan `--concurrency=1`.

Audit audio terbaru: **100 tes seluruh suite lulus**, termasuk regresi Guru/Siswa,
suara bawaan tanpa voice Indonesia, fallback pengajar/bawaan/TTS, contoh kata,
stale callback, dan pembatalan saat respons konfigurasi TTS native terlambat.
Kasus tambahan memeriksa batas preload tiga huruf dan tidak adanya fallback
TTS otomatis. Dua tes Python generator memastikan seluruh nama Indonesia,
preservasi contoh kata, dan kegagalan unduhan tidak menimpa aset yang sudah ada.
Analisis statis: **No issues found**. Log di `review/audio-last-test.log` dan
`review/audio-last-analyze.log` (log diabaikan Git).

**Audit sebelum upgrade neural: 5 tes browser lulus di Chrome dan 5 di Edge**,
mencakup async voiceschanged,
locale id, penolakan English, kode error asli, 52 MP3 nyata dan replay/stop.
Skenario voice tersedia memakai simulasi API; host tidak punya voice Indonesia
untuk uji TTS suara nyata. Runner memerlukan source SDK dan pemetaan CanvasKit
lokal sementara melalui CDP karena masalah path snapshot dan handler aset SDK
Windows. SDK terpasang tidak diubah. Probe terpisah menguji aktivasi pengguna
nyata tanpa melonggarkan kebijakan autoplay.

Setelah upgrade GadisNeural, probe Chrome dan Edge kembali memutar **52/52 MP3**
sampai selesai melalui klik pengguna, termasuk semua 26 aset neural. Hash build
dan decode MP3 diperiksa. Pengulangan runner Flutter browser dengan preload
tambahan terhalang OOM/kegagalan pembuatan thread SDK host, serta satu percobaan
suite terputus saat loading. Kelulusan lima tes browser sebelumnya tidak diklaim
sebagai hasil baru untuk upgrade ini. Tes Flutter VM (100), Python (2), lint dan
build web terbaru lulus.

**23 tes fitur/audio/screenshot** sebelumnya juga lulus ketika redesign visual
ditinjau. Screenshot tersebut merupakan bukti tahap redesign sebelum audit audio.

Build web JavaScript final berhasil, exit code 0 (`review/audio-last-build.log`).
Seluruh 52 MP3 disertakan di bundle web.
Kompilasi Android `:app:compileDebugKotlin` berhasil, 52 tugas Gradle, exit code 0
(`review/audio-android-compile.log`). Verifikasi terakhir memakai satu worker,
compiler in-process dan heap 1 GB tanpa mengubah konfigurasi proyek.
Ini bukan pengujian APK terpasang. Tidak ada perangkat ADB terhubung.
iOS tidak dibuild di host Windows ini; pemutaran fisik Android/iOS belum diuji.

Jalankan dari mobile: `flutter run -d chrome`. Verifikasi: `flutter analyze`,
`flutter test --concurrency=1`, dan `flutter build web --no-wasm-dry-run`.
Ulang screenshot: `flutter test --concurrency=1 --dart-define=CAPTURE_ALPHABET=true
test/alphabet_screenshot_test.dart`. Reload aplikasi dengan R di terminal Flutter;
perubahan platform native membutuhkan rebuild, bukan hot reload.
