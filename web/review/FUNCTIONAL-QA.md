# Functional QA aktual

> Pembaruan: [Final refinement](refinement/SUMMARY.md) menyelesaikan dua temuan kontras dan menyediakan bukti visual/regresi terbaru. Isi laporan di bawah adalah baseline implementasi sebelum refinement.

| Suite | PASS | FAIL | Bukti |
|---|---:|---:|---|
| Unit Node, actual `npm test` run | 15 | 0 | Console run sesi ini; 15 TAP cases |
| API integration | 15 | 0 | [integration-results.json](integration-results.json) |
| Chrome UI/E2E | 83 | 0 | [chrome-functional.json](chrome-functional.json) |
| Edge UI/audio/responsive | 64 | 0 | [edge-functional.json](edge-functional.json) |
| Form/privacy/responsive regression | 88 | 0 | [extra-results.json](extra-results.json) |
| Cross-client recording | 7 | 0 | [cross-platform-results.json](cross-platform-results.json) |
| Cross-client admin/progress | 5 | 0 | [cross-admin-results.json](cross-admin-results.json) |
| Focused errors/refinement | 38 | 0 | [final-checks.json](final-checks.json) |
| Build/protection guards | 6 | 0 | [protection-results.json](protection-results.json) |
| Built artifact rendering | 20 | 0 | [build-smoke.json](build-smoke.json) |
| Remaining admin actions | 14 | 0 | [admin-actions.json](admin-actions.json) |
| Session/logout recovery | 5 | 0 | [logout-results.json](logout-results.json) |
| Edge teacher/form/recording parity | 26 | 0 | [edge-roles.json](edge-roles.json) |
| Live student recommendation | 2 | 0 | [recommendation-results.json](recommendation-results.json) |

Total otomatis: **388 PASS / 0 FAIL**; SKIP 5 kelompok di bawah. Dua temuan kontras manual dihitung terpisah.

Unit: `npm test` terakhir menjalankan 15 kasus dan semuanya PASS. `npm run lint` adalah pemeriksaan syntax semua modul dan guard source, bukan klaim ESLint atau TypeScript. Proyek menggunakan JavaScript; tidak ada konfigurasi TypeScript existing. Build/guard log: [lint](lint.log), [build](build.log), [production guard](production-guard.log).

Pengujian API/UI memakai DB QA port 3308. Alur positif: login dua role, CRUD kelas/konten, approval soal, diagnostik empat aspek, jawaban server, real mic capture WAV → FFprobe upload → waiting_teacher → evaluasi guru → skor dan komentar siswa setelah login ulang. Administrasi juga diuji melalui form: reset akun QA, consent, rekomendasi, pendampingan/reversal, profil, pencarian lintas pagination, PDF periode dan unavailable AI.

Negatif/recovery: password salah, role terlarang, validasi server, opsi jawaban ilegal, izin AI tanpa wali, private recording siswa 403, interval laporan salah, offline/reconnect, transport 500, transport ditahan sampai timeout **30 detik**, config hilang/pulih. Fault injection hanya CDP pada browser QA; tidak menghasilkan data evaluasi palsu.

52/52 file diputar sampai event `ended` di masing-masing browser: [Chrome](audio-playback-chrome.json), [Edge](audio-playback-edge.json). Ini bukti playback/decoding, **bukan validasi baru pelafalan atau naturalitas**. Rapid clicks/single media/cleanup diuji di browser dan unit. Header private/no-store diuji melalui proxy.

Viewport: siswa 320/360/390/768/1024/1280/1366/1440/1920; guru 320/390/768/1280/1366/1440/1920, termasuk landscape 1024×768 dan ukuran desktop 1280×720/1366×768/1920×1080. Route utama dan formulir tidak meluber pada ukuran yang diuji. Tab dialog/Escape, preferensi gerakan/teks besar, target switch 44 px diuji; bukan pengujian screen reader lengkap.

## Bug yang diperbaiki

- Static path guard Windows sempat menolak root; root sekarang dinormalisasi dan private/tool/review path tidak disajikan.
- Pagination guru meluber di 320 px; diperbaiki dengan wrapping dan regression ukuran guru.
- Pencarian siswa awal hanya halaman aktif; kini query server lintas halaman, reset pagination, dan response race guard.
- Recording capture menghasilkan WAV sungguhan; late permission tidak menghidupkan ulang mic setelah route keluar. Download rekaman privat lama dibatalkan pada perubahan player.
- Navigasi setelah delete tidak ditimpa route lama; approval mengikuti ID versi hasil server dan revisi nilai mengirim nomor revision.
- Logout tetap menghapus kredensial lokal ketika offline; pesan membedakan cleanup perangkat dan revocation server. Panel profil tidak meregang mengikuti tinggi pengaturan; dua screenshot diambil ulang dari artifact build dan ukurannya diperiksa di 320/390/768/1440.

Cache QA lama mempunyai timer guru `1796990460` ketika jam lokal sekitar `1796292010` (Retry-After sekitar delapan hari). Cache lama tidak disentuh, throttle tidak dilonggarkan. Worker QA menggunakan cache berbeda. Percobaan harness awal juga diperbaiki: DOM belum mount, klik programatik bukan user gesture, flag mic auto-grant, menunggu elemen yang sedang dirender ulang, dan memeriksa file PDF lama. Tabel memakai run akhir, bukan menganggap percobaan gagal sebagai PASS.

## Batas audit

**5 SKIP:** production nyata/HTTPS-CORS hosting; successful generation AI; native fisik Android/iOS; Safari/perangkat mobile nyata; screen reader/audit AA lengkap. Tidak melakukan deployment, migrasi DB pengguna, Android build, atau mengulang suite mobile.

Warna acuan dipertahankan. Pengukuran `#677f84`/`#faf8ef` **3.99:1**, `#627b97`/`#f5f8fd` **4.11:1**: **dua FAIL manual untuk teks normal AA**. Tombol putih/teal **5.76:1 PASS**. Tidak mengklaim kepatuhan AA menyeluruh; perubahan warna acuan memerlukan keputusan desain pemilik. Selain itu belum ada benchmark load/heap jangka panjang atau audit keamanan formal; tidak mengklaim bebas memory leak hanya karena tidak ada exception saat E2E.
