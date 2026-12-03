# Final Integration & Release Preparation

3 Desember 2026. **HOLD: belum siap rilis lintas platform.** UI, database pengguna, dan audio tidak diubah.

## Hasil aktual

- Alur web siswa → diagnostik → pembelajaran → capture/replay mikrofon browser → upload privat → penilaian guru → detail hasil siswa → reload/login ulang: **7 PASS**. Input capture berupa WAV sintetis melalui getUserMedia; bukan validasi ucapan manusia atau perangkat native. [Bukti](e2e-results.json).
- Kontrak API administrasi, persistensi, authorization, validasi, snapshot diagnostik dan recovery: **39 PASS / 0 FAIL** pada API QA port 8008. [Bukti](api-contract-results.json). Skor QA 85/80 berasal dari input guru untuk menguji persistensi, bukan hasil penilaian kemampuan membaca sintetis.
- Rehearsal migrasi pada clone `bacatepat_qa_readiness_20261203`, MySQL 3308: **7 PASS / 0 FAIL**; 30 tabel existing dipertahankan, backup berhasil mengembalikan data dan flag baru. DB QA sumber tidak berubah oleh rehearsal. DB pengguna tidak diakses. [Bukti](migration-results.json).
- **52/52 SHA-256 identik** pada source, web release existing, dan APK debug yang dibangun ulang. Route dan aset visual tidak berubah. [Bukti](audio-sha256.json), [audit](configuration-audit.json).
- APK debug berhasil dikompilasi dan diverifikasi apksigner sebagai **Android Debug**, bukan signing distribusi. Lokasi: `mobile/build/app/outputs/flutter-apk/app-debug.apk`. API di APK ini adalah alamat QA emulator, bukan alamat production/perangkat fisik.
- Release signing debug telah dihapus. Build release sekarang berhenti secara eksplisit bila signing pemilik belum dikonfigurasi; juga mensyaratkan application ID resmi dan API HTTPS live. Tidak ada kredensial dibuat. [Log guard](release-guard-final.log).

Sampel stabilitas Chrome **PASS: 180 detik, 60 navigasi, tanpa HTTP error atau unhandled exception**. Bukan soak panjang/native atau bukti bebas memory leak. [Bukti](bounded-soak.json).

Gate akhir: **10 PASS / 2 FAIL / 9 SKIP** ([rincian](gate-results.json)). FAIL merupakan gate kesiapan artefak release dan kebijakan retensi pending; SKIP tidak dihitung PASS. Suite kasus di atas berbeda unit ukur; tidak dijumlahkan sebagai jumlah kasus aplikasi tunggal.

## Penghambat tersisa

1. **HIGH — artefak release:** belum ada `android/key.properties`, keystore pemilik, application ID yang disetujui, serta endpoint production HTTPS. APK release distribusi belum dibuat.
2. **HIGH — runtime native:** ADB kosong; Flutter hanya Windows/Chrome/Edge. Tidak menjalankan emulator lagi. Recording, permission, upload, Sofia, lifecycle Android serta build/runtime iOS tetap SKIP.
3. **HIGH — kebijakan retensi rekaman tertunda:** upload belum dinilai memiliki `delete_after` kosong. Scheduler hanya menghapus yang memiliki tenggat; file ini dapat tinggal tanpa batas jika guru tidak menilai/menghapus. Diperlukan keputusan masa simpan dan implementasi/test yang disetujui sebelum distribusi publik; kebijakan tidak diubah diam-diam.
4. **Hak distribusi:** kode/model Apache-2.0 terkonfirmasi, tetapi izin terpisah voice Sofia/hak output tidak dijelaskan eksplisit. Klarifikasi penerbit belum tersedia. Lihat [checklist](RELEASE-CHECKLIST.md).

## Perubahan terbatas

`android/app/build.gradle.kts` dan `android/key.properties.example` menyiapkan signing privat dan guard release. Tool `release_readiness_{e2e,migration,soak,audit}` menambah bukti QA; generator API existing diberi `__main__` guard agar import tidak menjalankan mutasi QA. Tidak ada perubahan Dart aplikasi, backend, schema, desain, atau MP3 pada tugas ini.

Tes analyzer/130 Flutter/web build sebelumnya tetap bukti historis di `../release-blockers/`; tidak diklaim dijalankan ulang karena source Dart tidak berubah. APK debug diuji kompilasi ulang untuk perubahan Gradle. Tidak membuat koleksi screenshot baru.

Percobaan awal harness diperbaiki: pembanding migrasi harus mengecualikan ledger schema-qualified dan membandingkan snapshot setelah fixture timestamp berubah; hasil siswa perlu membuka modal detail, bukan mengharapkan komentar di kartu ringkas. Alur dilanjutkan dari fixture yang sama dan lulus. Kompilasi Kotlin guard sempat gagal akibat nama package `java` bertabrakan dengan extension Gradle; import eksplisit memperbaikinya, kemudian debug build dan guard akhir diuji. Kegagalan harness/intermediate ini bukan dinyatakan PASS; hasil akhir dibedakan dari log percobaan awal.

Lanjutan: [native/manual](NATIVE-TESTING.md), [migrasi](MIGRATION-GUIDE.md), [release/privacy/lisensi](RELEASE-CHECKLIST.md).
