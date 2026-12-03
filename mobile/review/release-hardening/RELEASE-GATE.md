# Release gate

**HOLD**: keberhasilan tes lokal tidak sama dengan persetujuan privasi, lisensi atau validasi lintas platform.

## PASS yang dijalankan

- 59 pemeriksaan PHP: retensi, preview tanpa perubahan, gating, notice in-memory, grace, idempotensi, path safety, upload WAV FFprobe aktual, evaluasi, grade/DTO sesudah expiry, authorization/consent. [Log](tests.log).
- 14 konfigurasi/CLI/build-wrapper/protection checks. [JSON](configuration-tests.json).
- 2 migration down/up checks pada clone; data recording existing identik. [Log](migration-cycle.log).
- Regression existing retention dan cross-class ownership: dua suite PASS. [Retensi](retention-regression.log), [ownership](ownership-regression.log).
- Gradle Kotlin/signing guard diuji dan menolak release tanpa kredensial sesuai rancangan. [Log](signing-guard.log). Bukan PASS signing distribusi.
- APK debug dikompilasi untuk perubahan backup manifest; allowBackup=false terbukti di APK. Runtime/OEM belum diuji. Tidak ada perubahan Dart/UI sehingga tidak mengulang 130 Flutter tests, analyzer atau seluruh browser suite historis.
- 52/52 MP3 Sofia identik; source UI, Arimo, logo, reference dan 31 route tidak berubah. Tidak membuat screenshot.
- Secret scan tidak menemukan pola kandidat dalam cakupan file/commit yang tercatat. Ini audit heuristik, bukan jaminan menyeluruh atau verifikasi remote credential.

**75 pemeriksaan terstruktur PASS / 0 FAIL** = 59 PHP + 14 konfigurasi + 2 migrasi. Terpisah, dua regression suite PASS. Checksum 52 file, build/guard, lint dan scan tidak ditambahkan menjadi kasus fungsi aplikasi. Percobaan harness dan reproduksi bug header sebelum perbaikan tidak dimasukkan sebagai PASS; run akhir lulus setelah diperbaiki.

## Memerlukan persetujuan pemilik: BLOCKED

- Sahkan pending 30 hari, notice/grace 7 hari, reviewed teacher/fixed, pemrosesan data anak dan metadata/transkrip/backup. Email guru kosong/gagal memblokir auto-deletion; harus ada saluran pemberitahuan yang terbukti. Tentukan penanganan latihan pending setelah audio expired; tidak mengarang nilai/menandai selesai otomatis.
- Izinkan migrasi DB pengguna dan aktivasi notice/deletion. Default/template semua sakelar false; hanya DB/file QA diuji. Tidak ada actual user deletion, email nyata atau deployment.
- Sahkan application ID, kepemilikan key, versioning dan provisioning keystore bila diperlukan. Identitas permanen tidak ditetapkan.

## Memerlukan hosting/credential: BLOCKED/SKIP

Endpoint production HTTPS, origin CORS, DB user terbatas/password, APP_KEY existing, SMTP delivery, cron/worker/monitoring, filesystem ACL/backup dan key signing pemilik belum tersedia. Guard yang lulus offline tidak membuktikan DNS/TLS, deliverability, domain ownership, signature resmi atau installability. APK/AAB release belum dibuat; APK debug tetap QA.

## Memerlukan perangkat: SKIP tetap

Tidak ada Android fisik pada pemeriksaan terakhir; host Windows tanpa Xcode. Tidak mencoba emulator lagi. Tujuh SKIP historis tetap: native execution, iOS build/device, pembaca layar, semua kombinasi tombol/modal, microphone native, sustained native memory/jank/load soak, dan full WCAG. Sampel browser/semantics historis bukan pengganti. Native backup/secure storage/force-kill dan human microphone juga belum divalidasi.

Ikuti [langkah manual existing](../release-readiness/NATIVE-TESTING.md) setelah perangkat/staging tersedia. Tugas ini tidak menjalankan ulang pemeriksaan perangkat fisik karena ketersediaannya belum berubah dan tidak ada perangkat disediakan.

## Legal/privasi: BLOCKED

Kode/model Apache VERIFIED; voice/dataset/output rights UNCERTAIN. Clearance distribusi audio belum lengkap. Tidak ada larangan upstream yang dikarang dan tidak ada penggantian/regenerasi 52 aset. [Audit resmi dan batasnya](AUDIO-LICENSE-AUDIT.md).

Privacy file-retention mechanics terimplementasi dan diuji; **kebijakan belum aktif**. Penghapusan audio tidak menghapus transkrip, nilai/metadata atau backup. Kebijakan tertulis pemilik dan bukti delivery/perangkat/hosting masih diperlukan sebelum gate publik dapat ditutup.
