# Final Release Checklist

**Keputusan: HOLD. Internal acceptance bukan persetujuan rilis publik atau UAT pengguna.**

| Area | Status | Bukti / pekerjaan tersisa |
|---|---|---|
| Alur siswa/guru/administrasi dua frontend | PASS lokal | 30 pemeriksaan terstruktur baru; [scenarios.json](scenarios.json). Tidak menambah baseline 584. |
| Backend dan DB bersama | PASS lokal | Worker Laravel QA8009 + MySQL QA3308, correlated ID dan SQL independen. Tidak menyentuh DB pengguna. |
| Freeze produk/route/design | PASS lokal | 143 source file dalam scope hash identik; tidak mengubah 31 route masing-masing frontend, desain, logo atau teknologi. [Proteksi](protection.json). |
| 52 Sofia source/website/Flutter | PASS integritas | Seluruh byte identik. Playback sampel aktual; naturalitas/pelafalan tidak divalidasi ulang. |
| Authorization/rekaman privat/conflict | PASS scope lokal | SEC01–SEC05; privacy source hardening tetap. Bukan sertifikasi security atau race multi-worker penuh. |
| Retensi dan pemberitahuan | TETAP NONAKTIF | Tidak mengaktifkan policy/delete/notify atau scheduler; default pending30/warning7 tetap usulan. Baseline hardening dipertahankan, tidak diaudit ulang. |
| Migrasi DB pengguna | BELUM DIIZINKAN | Tidak diterapkan; prosedur dan kebutuhan persetujuan tetap mengacu baseline mobile. |
| Production HTTPS/domain/CORS/storage/SMTP/operasional | SKIP / BLOCKER | Membutuhkan hosting dan konfigurasi pemilik yang sah. Tidak deploy. L01. |
| ID aplikasi, keystore/signing dan APK/AAB distribusi | BLOCKER native release | Persetujuan/kredensial pemilik diperlukan sesuai baseline. Tidak membuat signing palsu atau menamai APK debug sebagai release. |
| Android/iOS native, hardware/lifecycle | SKIP / BLOCKER lintas platform | ADB kosong; iOS belum dijalankan. L03. |
| Safari/browser mobile fisik | SKIP | Tidak mengklaim dukungan sudah tervalidasi. L04. |
| Screen reader/AA menyeluruh | SKIP | Baseline subset keyboard/AX/kontras bukan audit lengkap. L05. |
| AI generation berhasil | SKIP | Provider QA nonaktif; wajib ditutup apabila masuk scope/claim rilis. L02. |
| UAT siswa/guru/pengelola sebenarnya | SKIP / BLOCKER sign-off | Tidak ada peserta atau persetujuan pengguna nyata. L06. |
| Hak distribusi Sofia | HOLD / BLOCKER legal | Model/code license tidak otomatis menyelesaikan hak voice/dataset/output. [Audit baseline](../../mobile/review/release-hardening/AUDIO-LICENSE-AUDIT.md) tetap berlaku; tidak ada clearance baru. |
| Kebijakan privasi/retensi anak/metadata/transkrip/backup | HOLD / persetujuan pemilik | Mekanisme teknis tidak menggantikan kebijakan dan izin operasional. Tidak menghapus rekaman pengguna. |

Tidak menjalankan ulang analyzer/build native, 584 assertion website, atau suite hardening mobile: tidak ada perubahan source produk yang memerlukannya. Artifact website dan bundle Flutter existing benar-benar dipakai untuk pengujian baru. Cold deep-link/restart, sustained performance/memory dan pengujian production tetap berada di batas yang belum tervalidasi.

Urutan penutupan: pemilik menetapkan scope/kebijakan dan menyelesaikan legal audio; menyediakan staging/konfigurasi/signing; pengujian perangkat/AT; UAT peserta nyata; perbaikan temuan serta regression terfokus; sign-off rilis. Checklist ini tidak memberi izin deployment, migrasi DB pengguna, aktivasi retensi atau penghapusan data.
