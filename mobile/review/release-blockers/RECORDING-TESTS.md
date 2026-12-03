# Pengujian recording

## Implementasi

Timer/preview simulasi diganti `record` 7.2.0 untuk stream PCM 16-bit mono 16 kHz. Durasi berasal dari jumlah sampel aktual; WAV dibentuk tanpa mengubah audio Sofia. Batas 60 detik, penolakan rekaman kurang dari satu detik/kosong, cancel/rerecord, replay aktual, status playback dari event player, dan cleanup route/background tersedia. `audioplayers` 6.8.1 dipakai untuk rekaman privat, bukan untuk mengganti player Sofia.

Permission Android: `RECORD_AUDIO`; iOS: `NSMicrophoneUsageDescription`; web: izin mikrofon pada HTTPS/localhost. Error permission, NotFoundError, timeout, stream interruption dan unggahan ditangani. Prompt mikrofon mempunyai deadline; cleanup yang menunggu respons OS tidak menahan loading UI.

`LearningAudioFocus` menghentikan sumber aktif sebelum recording/playback lain. Generation guard membatalkan operasi terlambat. PCM berada di memori sampai diunggah; file cache playback native yang dibuat dari bytes dibersihkan saat cancel/dispose. Backend menyimpan rekaman privat dengan bearer authorization dan consent; tidak membuat hasil membaca palsu. Dua tombol sumber audio tetap independen dengan satu pemutaran aktif.

## Hasil aktual

- Chrome: deny permission lalu grant/retry, NotFoundError yang diinjeksi, capture melalui getUserMedia, cancel, stop, replay, klik cepat, upload, dan perpindahan materi diuji. Track mikrofon benar-benar ended setelah stop/cancel.
- WAV upload diperiksa: RIFF/WAVE, mono, PCM16, 16000 Hz, durasi 1-60 detik. File kemudian diunduh oleh guru melalui API privat dan diputar; penilaian guru tersimpan pada server.
- Sofia dihentikan sebelum capture; maksimum satu media aktif, playbackRate dan volume tetap 1. Tidak ada fallback Inggris/laki-laki/browser TTS baru.
- Edge: prompt aktual API, penolakan izin, capture, stop track, replay dan cleanup ketika meninggalkan route lulus (5 cek). Event exception JavaScript diaktifkan.
- Semua input browser adalah WAV sintetis melalui perangkat capture virtual browser. Ini menguji pipeline actual, **bukan validasi ucapan manusia atau naturalitas**.

Bukti: [Chrome](ui-e2e-results.json), [Edge](edge-recording-results.json), [screenshot](evidence/recording-actual.png), [SHA-256](audio-sha256.json). WAV uji tersimpan hanya di `.dart_tool/release-blockers-captured.wav` dan storage privat QA, tidak ditambahkan sebagai aset pembelajaran.

## Native dan kendala

APK debug berhasil dibangun dengan plugin native. AVD `Medium_Phone_API_37.0` dicoba dua kali secara read-only, headless, no-audio, no-snapshot-save. Image menaikkan RAM menjadi 4096 MB walau diminta 1536 MB. Windows commit tersisa 3769 MB, lalu 3527 MB; kedua boot gagal sebelum adb mengenali perangkat. WHPX tersedia. Hanya daemon Gradle milik build QA ini dihentikan untuk percobaan kedua; pengaturan memori host dan data AVD tidak diubah.

Lihat [boot pertama](logs/emulator-runtime-error.log), [retry](logs/emulator-retry-error.log), [inventaris AVD](logs/emulators.log), dan [devices](logs/devices.json).

`integration_test/release_blockers_test.dart` dan `tool/release_blockers_native.py` disiapkan untuk login API, dialog permission OS, penolakan input virtual senyap, dan playback Sofia native. **Belum dijalankan; SKIP, bukan PASS.** Jalankan hanya pada emulator QA serial `emulator-5580` yang dimulai read-only, dengan API QA 8008 dan fixture.json.

Ucapan manusia pada Android/iOS, gangguan panggilan telepon, permission native setelah background, speaker fisik, dan Xcode/iOS masih memerlukan verifikasi perangkat. Tidak ada klaim perekaman mobile atau kualitas suara lulus hanya dari build.
