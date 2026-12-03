# Hasil regresi

| Pemeriksaan yang dijalankan | Hasil dan bukti |
| --- | --- |
| Flutter automated tests | 130 PASS / 0 FAIL, [log](logs/flutter-tests-final.log) |
| Analyzer/type checking | PASS, [log](logs/analyze-final.log) |
| PHP lint | 10 PASS / 0 FAIL, [JSON](php-lint.json) |
| Web release aplikasi utama | PASS, [log](logs/build-web-release.log) |
| APK debug QA | PASS, [log](logs/build-apk.log) |
| Source/web utama/web E2E/APK Sofia | 52/52 SHA-256 identik pada masing-masing, [manifest](audio-sha256.json) |
| Responsif | 248 render: 31 route x 8 konfigurasi; lebar 320/360/390/414/430, tablet 768, landscape 844x390, text scale 200% |
| Semantics | 12 sampel guideline existing lulus; bukan audit screen reader penuh |
| Chrome UI terintegrasi | 22 PASS / 0 FAIL, [bukti](ui-e2e-results.json) |
| Edge recording | 5 PASS / 0 FAIL, [bukti](edge-recording-results.json) |

Dua FAIL lama (simpan siswa tidak persisten; diagnostik API tidak muncul) kini mempunyai bukti UI/API PASS. Regresi yang ditemukan selama implementasi juga diperbaiki: antrean fokus audio menahan playback; halaman lama membaca sesi yang sudah berubah; listener dengan child const menahan pembaruan data; tab kelas memanjang pada banyak kelas; slider retensi menolak nilai server di bawah 90. Tes khusus pembaruan halaman dan retensi ditambahkan.

File terlindungi: aset Sofia, font Arimo, logo/ilustrasi, `core/theme`, serta `app/navigation_plan.dart` tidak berubah. Perubahan UI dibatasi pada state nyata, error/retry, pembaruan data, filter kelas yang dapat di-scroll, dan rentang slider yang sesuai API. Tidak ada redesign.

## Investigasi tujuh SKIP sebelumnya

| Pemeriksaan | Status sekarang | Alasan/batas bukti |
| --- | --- | --- |
| Native device execution | SKIP | AVD API37 tersedia, tetapi dua boot read-only gagal: minimum commit RAM 4096 MB, tersisa 3769 lalu 3527 MB. Tidak ada perangkat Android fisik terhubung. |
| iOS build/device | SKIP | Host Windows tidak menyediakan Xcode atau perangkat iOS. |
| TalkBack/VoiceOver/NVDA | SKIP | Audit pembaca layar manual belum dijalankan. Semantics otomatis hanya sampel. |
| All buttons and every modal permutation | SKIP | 22 cek UI Chrome, 5 cek Edge dan suite Flutter memperluas cakupan; kombinasi seluruh tombol/modal pada semua role belum exhaustif. |
| Native microphone end-to-end | SKIP | Capture web diuji dengan WAV sintetis. Emulator gagal boot; capture ucapan manusia Android/iOS belum diuji. |
| Sustained memory/jank/load soak | SKIP | Tidak ada soak panjang atau bukti ketiadaan memory leak. Kegagalan RAM emulator adalah kendala host, bukan hasil profiler aplikasi. |
| Full WCAG conformance | SKIP | 248 render responsif dan 12 sampel guideline tidak membuktikan kepatuhan penuh WCAG 2.2 AA. |

Kesiapan rilis lintas platform masih ditahan oleh verifikasi native/perangkat dan aksesibilitas manual yang belum tersedia. Temuan Medium kontras kecil `white70` pada hasil dari QA sebelumnya tetap tercatat di [audit sebelumnya](../final-qa/ACCESSIBILITY-AUDIT.md); tidak ada klaim WCAG penuh atau redesign untuk menutup temuan itu.

Artefak: `mobile/build/web/`, `mobile/build/app/outputs/flutter-apk/app-debug.apk`. APK debug dikonfigurasi untuk API QA emulator `http://10.0.2.2:8008/api/v1`, bukan alamat produksi atau APK bertanda tangan rilis. Build JavaScript digunakan; WASM tidak ditargetkan. Warning KGP dari flutter_tts existing tidak menyebabkan kegagalan APK saat ini.
