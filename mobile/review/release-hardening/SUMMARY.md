# Final Release Hardening

3 Desember 2026. **HOLD untuk distribusi publik/lintas platform.** Pekerjaan lokal selesai; aktivasi kebijakan dan infrastruktur belum disetujui/tersedia.

## Selesai

- Retensi terkonfigurasi: usulan pending 30 hari; pemberitahuan 7 hari; reviewed tetap preferensi guru existing (default DB 90 hari), atau override fixed lewat environment. Scheduler default hanya preview. Penghapusan memerlukan approval, enablement, flag execute, tenggat lewat, pemberitahuan berhasil, dan masa tenggang penuh. Tidak ada penghapusan data pengguna atau email nyata pada tugas ini.
- Deadline pending baru hanya disimpan setelah kebijakan diaktifkan. Rekaman existing tanpa deadline dihitung dari tanggal submit; yang sudah dinilai memakai deadline existing. Evaluasi mengganti deadline pending dan membatalkan notice lama. File boleh dihapus, nilai/progres/riwayat tidak.
- Guard production backend, template development/QA/production tanpa secret, wrapper build production, signing melalui file privat atau environment, serta Android Auto Backup dinonaktifkan. Identitas permanen tidak ditetapkan.
- Bug header privat diperbaiki: constructor BinaryFileResponse menambahkan public meski controller memberi private/no-store. Tes sebelum perbaikan gagal ([bukti](cache-before-fix.log)); setPrivate eksplisit dan nosniff kini lulus. No-store sebelumnya tetap ada; tidak ada klaim kebocoran/cache yang benar-benar terjadi.
- Migrasi tiga kolom notice hanya diterapkan pada DB QA port 3308 (clone dan QA API). Rollback/reapply diuji pada clone. **DB pengguna dan api/.env tidak diubah.**
- UI, Arimo, logo, 31 route, pitch/tempo, single playback dan 52 MP3 Sofia tidak diubah. Tidak ada screenshot baru.

## Hasil aktual

| Pengujian | Hasil / bukti |
| --- | --- |
| Retensi, notice, dry-run, privacy, authorization, upload WAV FFprobe, evaluasi dan hasil setelah expiry | **59 PASS / 0 FAIL**, [tests.log](tests.log). File Storage::fake dan email ArrayTransport di memori; transaksi DB rollback. |
| Konfigurasi CLI/production/build wrapper, scheduler, proteksi source/audio | **14 PASS / 0 FAIL**, [configuration-tests.json](configuration-tests.json). URL/credential unit fixture tidak dihubungi atau dipakai deploy. |
| Migrasi down/up pada clone | **2 PASS / 0 FAIL**, [migration-cycle.log](migration-cycle.log). |
| Regresi retensi dan cross-class ownership existing | Dua suite PASS, [retensi](retention-regression.log), [ownership](ownership-regression.log). |
| Signing release tanpa kredensial | Ditolak sesuai rancangan; [guard](signing-guard.log). Bukan APK release berhasil. |
| Android backup protection | APK debug dikompilasi ulang; manifest APK menunjukkan allowBackup=false. [Bukti](backup-manifest.log). Bukan validasi perilaku OEM/perangkat. |
| Audio Sofia | 52/52 SHA-256 source dan APK debug identik; [source](audio-sha256.json), [bundle](audio-bundle-sha256.json). Tidak ada regenerasi. |
| Secret scan | Tidak ada pola kandidat pada file non-ignored dan commit lokal yang tercatat; [cakupan/batas](secret-scan.json). Bukan bukti absolut tidak ada secret. |

Percobaan harness awal diperbaiki karena PHPUnit tidak tersedia, sender mail fixture belum diset, dan ACL temporary directory Windows. Hasil tabel adalah run akhir; tidak menandai percobaan gagal sebagai PASS. Tidak mengulang 130 Flutter tests atau seluruh browser suite. Analyzer/web build historis tidak diklaim sebagai run baru.

## Memerlukan persetujuan pemilik

1. Sahkan usulan pending 30 hari, warning/grace 7 hari, reviewed teacher/fixed; kebijakan metadata/transkrip/backup, consent anak, dan penanganan latihan pending yang filenya kedaluwarsa. Belum ada perubahan otomatis terhadap nilai atau status penyelesaian latihan.
2. Sahkan ID aplikasi. Usulan bersyarat `id.bacatepat.mobile`, bukan identitas yang sudah ditetapkan atau klaim kepemilikan domain/store.
3. Izinkan migrasi DB pengguna, provisioning signing key bila diperlukan, pengiriman pemberitahuan nyata dan penghapusan aktual. Seluruh sakelar tetap false pada template/default.

## Memerlukan perangkat fisik

Android/iOS recording, permission, lifecycle/interupsi, mic/audio hardware, secure storage/backup OEM dan pembaca layar tetap SKIP. Tujuh SKIP historis tidak berubah menjadi PASS; rujuk [gate](RELEASE-GATE.md).

## Memerlukan hosting/kredensial

Domain/API HTTPS milik pemilik, CORS origin sebenarnya, DB user terbatas, secret existing, SMTP dengan bukti delivery, scheduler/monitoring, dan keystore resmi belum tersedia. Tidak ada deploy, APK/AAB distribusi baru, atau kredensial buatan. APK debug adalah QA saja.

## Legal/privasi belum terselesaikan

Kode/model Libra Apache-2.0 **VERIFIED**; hak Sofia/dataset/output **UNCERTAIN**. Gate clearance distribusi audio **BLOCKED**, tanpa menyatakan upstream melarang distribusi. Aktivasi retensi, kebijakan data anak/metadata/backup, dan validasi pemberitahuan nyata juga masih menunggu pemilik. [Audit audio](AUDIO-LICENSE-AUDIT.md).

Rincian: [retensi](PRIVACY-RETENTION.md), [production](PRODUCTION-SETUP.md), [signing/identity](ANDROID-SIGNING.md), [gate akhir](RELEASE-GATE.md).
