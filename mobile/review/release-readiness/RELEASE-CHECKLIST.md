# Release checklist

## Android dan artefak

| Pemeriksaan | Status / bukti |
| --- | --- |
| Debug QA APK build ulang | PASS; [log](debug-build.log), `mobile/build/app/outputs/flutter-apk/app-debug.apk`. Kompilasi bukan runtime. |
| Sertifikat APK | PASS pemeriksaan: apksigner verify sukses, DN Android Debug. **Bukan signature release.** [Log](apk-signature.log). |
| Release tidak memakai debug signing | PASS guard: build ditolak dengan pesan signing pemilik belum tersedia. [Log](release-guard-final.log). |
| APK release untuk distribusi | FAIL gate kesiapan: key.properties/keystore pemilik belum tersedia. Tidak ada APK release baru atau kredensial buatan. |
| Application ID | Debug tetap `com.example.mobile`; identitas resmi belum diputuskan. Release mewajibkan `BACATEPAT_APPLICATION_ID` dan menolak `com.example.*`. Namespace/native class tetap sama. |
| Version | `1.0.0+1`; pemilik harus memastikan versionCode lebih tinggi dari rilisan terdahulu. Riwayat store belum diverifikasi. |
| Icon/splash | Audit source: icon BACATEPAT custom dan splash logo existing dipertahankan; warna #FBF8F0. Tampilan launcher/startup pada perangkat SKIP. |
| Permissions | INTERNET dan RECORD_AUDIO; iOS memiliki deskripsi penggunaan mikrofon. Runtime permission/lifecycle native SKIP. |
| UI/audio/routes | PASS: tidak ada perubahan router/inventori route, theme, assets; 52 SHA-256 identik source/web/APK. |

Salin `mobile/android/key.properties.example` menjadi `key.properties` lokal dan isi **kredensial milik pemilik**. File asli dan keystore diabaikan Git. Tidak ada secret dalam template. `storeFile` absolut atau relatif ke folder android. Gunakan kunci existing yang benar untuk update aplikasi; jangan membuat kunci pengganti sembarang.

Setelah endpoint, app ID dan signing resmi tersedia:

```powershell
cd mobile
$env:ORG_GRADLE_PROJECT_BACATEPAT_APPLICATION_ID='ID_RESMI_DISETUJUI'
flutter build apk --release --dart-define=API_BASE_URL=https://HOST-PRODUCTION/api/v1 --build-name=VERSI --build-number=BUILD_NUMBER
# Lalu verifikasi sertifikat memakai apksigner dari Android SDK yang terpasang.
```

Placeholder harus diganti. Guard release menolak signing kosong/debug alias, ID contoh, URL selain HTTPS, loopback, URL berkredensial/query/fragment, path bukan `/api/v1`, dan demo mode. Cabang missing-signing telah diuji aktual; cabang lainnya diaudit source, belum diuji dengan signing pemilik. Keberadaan keystore saja tidak membuktikan kepemilikan: cocokkan fingerprint sertifikat dengan catatan pemilik/store sebelum distribusi. Tidak menjalankan publish/install production.

## API, credentials, environment

Environment yang tersedia adalah **local**, APP_DEBUG=true, URL HTTP, DB password kosong. Ini konfigurasi lokal, bukan bukti konfigurasi production. Nilai secret tidak disalin. [Audit aman](configuration-audit.json).

Production runtime/TLS/deploy: SKIP karena endpoint dan akses environment belum tersedia. Sebelum rilis wajib APP_ENV=production, APP_DEBUG=false, APP_KEY existing terjaga, LOG_LEVEL sesuai, user DB terpisah dengan password dan privileges minimum, HTTPS valid, CORS `WEB_ORIGINS` allowlist origin sebenarnya, hanya `api/public` menjadi webroot. Jangan deploy `.env`, dump, tooling, `.dart_tool`, storage privat, atau review fixtures ke web publik. Pastikan php upload/post body limit mengakomodasi WAV 60 detik, FFprobe/FFmpeg tersedia, scheduler berjalan, queue worker dikonfigurasi bila fitur AI digunakan. Jangan menjadikan server PHP development sebagai server production.

Role middleware mengecek akun aktif dan role; endpoint data menggunakan scope kepemilikan. Token Sanctum berlaku 30 hari; logout mencabut token; password guru membutuhkan password lama dan mencabut sesi lain. Mobile memakai FlutterSecureStorage, web membutuhkan HTTPS. Audit origin/CSP, expiry nyata, TLS, secure storage perangkat, backup OS dan infrastructure hardening production tetap perlu dijalankan pada deployment sebenarnya. Tidak ada klaim penetration test lengkap.

## Privasi rekaman

- Capture aktual PCM mono 16 kHz di memori, batas 60 detik. File replay sementara native dibersihkan pada cancel/dispose; crash/kill dan permission interupsi native masih SKIP.
- Upload membutuhkan consent wali dan attempt milik siswa yang aktif; AI memerlukan consent AI serta konfigurasi provider. Tidak mengirim rekaman ke AI bila syarat tersebut tidak terpenuhi. HTTPS dipersyaratkan release, tetapi koneksi QA HTTP lokal bukan bukti keamanan transport production.
- Backend menyimpan file di `storage/app/private/recordings`, stream authenticated scoped teacher, response private/no-store. Consent yang dicabut menolak stream. Penghapusan file dan retensi existing sudah diuji pada QA sebelumnya; tidak menjalankan penghapusan data pengguna.
- Retensi setelah evaluasi mengikuti konfigurasi guru 1–180 hari. `rekaman:retensi` dijadwalkan harian; infrastruktur production harus menjalankan scheduler dan memonitor kegagalannya.
- **HIGH / terbuka:** upload yang belum dievaluasi tidak mendapat `delete_after` pada implementasi existing. Query read-only QA membuktikan 2 file pending tanpa tenggat ([bukti](privacy-evidence.json)). File dapat bertahan tanpa batas bila guru tidak menilai/menghapus. Tentukan batas masa simpan pending bersama pemilik, kebijakan notifikasi/penghapusan, lalu implementasikan dan uji sebelum distribusi publik. Tugas ini tidak mengarang kebijakan atau menghapus file untuk menutup temuan.
- Enkripsi at rest, backup terenkripsi, penghapusan dari backup, masa retensi metadata/hasil, kebijakan privasi pengguna dan permintaan penghapusan belum diverifikasi pada production. Penghapusan file API menyisakan metadata/evaluasi; bukan penghapusan seluruh akun/data.

## Izin audio Sofia

Diperiksa ulang 3 Desember 2026: [model card resmi](https://huggingface.co/Ekam/Libra-TTS) menyebut bahasa Indonesia, Sofia dan Apache-2.0; [LICENSE kode upstream](https://github.com/ekambrar100/Libra-TTS/blob/main/LICENSE) Apache-2.0. Paket lokal menyimpan LICENSE/NOTICE serta provenance revisi `a29b9e64155bffd08966f180502ca412cb358c92`. Akses ulang URL pinned revision melalui browser riset gagal; salinan lokal pinned tersedia, sehingga verifikasi online terbaru hanya pada halaman upstream saat ini.

**Belum pasti:** model card/README/lisensi yang diperiksa tidak menyediakan izin aktor Sofia terpisah atau penetapan eksplisit hak audio hasil generasi. Apache kode/model dan persetujuan kualitas pengguna tidak otomatis membuktikan hak pihak ketiga atas seluruh output. Distribusi publik yang membutuhkan kepastian hak tersebut menunggu klarifikasi tertulis penerbit atau bukti izin yang setara. Tidak mengklaim MP3 berlisensi Apache/domain publik. Tidak menghubungi pihak luar, mengganti atau meregenerasi aset. [Catatan provenance existing](../../assets/audio/alphabet/DISTRIBUTION.md).

## Pengujian lanjutan

Tujuh SKIP asli tetap terbuka; rincian dan langkah konkret di [NATIVE-TESTING.md](NATIVE-TESTING.md). Sampel web tiga menit hanya bukti terbatas. Tidak ada klaim bebas memory leak, full WCAG, validasi Android/iOS, atau readiness lintas platform.
