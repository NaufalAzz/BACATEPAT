# Native testing dan tujuh SKIP

## Pemeriksaan lingkungan aktual

`adb devices -l`: daftar kosong ([log](adb-devices.log)). `flutter devices --machine`: Windows, Chrome, Edge; tidak ada Android/iOS ([log](flutter-devices.json)). Host Windows tidak menyediakan Xcode. Tidak menjalankan emulator, instalasi APK, atau capture native pada tugas ini.

| SKIP sebelumnya | Investigasi/hasil saat ini |
| --- | --- |
| Native device execution | SKIP: perangkat fisik tidak terhubung. APK debug kompilasi saja. |
| iOS build/device | SKIP: membutuhkan macOS/Xcode dan perangkat. Swift export file juga belum dikompilasi di iOS. |
| TalkBack/VoiceOver/NVDA | SKIP: audit pembaca layar interaktif belum dilakukan; headless semantics bukan pembaca layar. |
| Seluruh tombol/modal/permutasi | SKIP untuk cakupan menyeluruh. Tambahan modal detail hasil siswa kini diuji aktual dan lulus; cakupan lain tetap mengacu QA sebelumnya. |
| Native microphone end-to-end | SKIP: Chrome menangkap input WAV sintetis melalui mikrofon browser, bukan hardware/ucapan manusia. |
| Sustained memory/jank/load soak | SKIP untuk soak panjang/native/frame profiler. Sampel web 180 detik dicatat terpisah di `bounded-soak.json`; JS heap tidak mencakup seluruh heap Flutter atau memori native. |
| Full WCAG conformance | SKIP: render matrix dan guideline sampel sebelumnya tidak cukup untuk menyatakan WCAG 2.2 AA penuh. |

## Prosedur Android fisik

Gunakan perangkat dan akun staging/demo dengan izin wali; jangan memakai data produksi. Aktifkan USB debugging, hubungkan USB, izinkan RSA pada perangkat, lalu:

```powershell
adb devices -l
flutter devices
# Gunakan server staging HTTPS yang benar-benar dapat dijangkau perangkat.
flutter build apk --debug --dart-define=API_BASE_URL=https://ALAMAT-STAGING/api/v1
adb -s SERIAL install -r build/app/outputs/flutter-apk/app-debug.apk
```

`ALAMAT-STAGING` dan `SERIAL` harus diganti; tidak ada server staging diasumsikan tersedia. APK QA yang sekarang dibuat menunjuk 10.0.2.2:8008 dan tidak cocok untuk ponsel fisik. Jangan uninstall aplikasi berdata pengguna agar tidak kehilangan data; konflik signing harus ditangani pada profil/perangkat QA terpisah.

Catat model, OS, app version, serial yang disamarkan, API build, waktu, hasil dan log yang disunting dari token:

1. Instal/start/login siswa; invalid password, akun role salah, nonaktif, logout/login dan session restore. Pastikan endpoint admin ditolak bagi siswa dan siswa lain tidak dapat membaca hasil/audio.
2. Buka diagnostik aktual; submit belum lengkap ditolak, selesaikan, refresh, pastikan hasil server tetap sama. Buka materi dan latihan oral yang benar-benar tersedia.
3. Tolak permission mikrofon, coba ulang; cabut permission dari Settings, uji penolakan permanen. Uji mikrofon tidak tersedia/interupsi bila perangkat memungkinkan. Pastikan loading berakhir dan pesan sesuai kondisi aktual.
4. Izinkan mikrofon; rekam ucapan manusia 2–10 detik, stop, dengarkan, replay cepat, rekam ulang, cancel. Periksa indikator durasi, rekaman kosong/terlalu singkat, batas 60 detik, serta lampu mikrofon mati sesudah cancel/keluar/background.
5. Saat Sofia diputar mulai rekaman; tidak boleh ada suara Sofia bersamaan. Uji seluruh 26 nama huruf dan 26 kata lokal; rapid tap/replay, navigasi, home/background/resume, panggilan/interupsi. Jangan mengubah rate/pitch/volume aset untuk pengujian.
6. Offline saat upload: pesan error dan retry tanpa upload ganda; pulihkan koneksi. Upload valid, guru login/replay file privat, nilai dan simpan, siswa login ulang/buka detail hasil: nilai/komentar harus sama. Restart app dan ulangi pemeriksaan persistensi.
7. Guru hapus file dan uji file tak dapat diakses lagi; uji consent dicabut dan retensi hanya pada fixture. Periksa temp file, logcat exception, mic/audio setelah route pop dan background. Catat konsumsi memori/frame pada sesi panjang memakai DevTools/perangkat, bukan headless JS metrics.
8. Uji 320–430 px, tablet bila didukung, landscape, text scale 200%, keyboard, TalkBack, focus order, safe area dan kontrol yang terscroll. Dokumentasikan hasil aktual, bukan checklist bertanda PASS otomatis.

## iOS

Pada macOS jalankan `flutter build ios --no-codesign` untuk kompilasi awal, lalu signing resmi dan instal pada perangkat. Ulangi semua skenario recording/audio/lifecycle dan VoiceOver. Audit `NSMicrophoneUsageDescription`, permission ditolak dari Settings, AVAudioSession/interupsi dan ekspor PDF. Konfigurasi permission di source belum membuktikan runtime iOS lulus.
