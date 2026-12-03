# Website BACATEPAT

> Pembaruan: [Final refinement](refinement/SUMMARY.md) menyelesaikan dua temuan kontras dan menyediakan bukti visual/regresi terbaru. Isi laporan di bawah adalah baseline implementasi sebelum refinement.

3 Desember 2026. **Implementasi lokal tersedia; rilis publik tetap HOLD.** Baseline: [release hardening mobile](../../mobile/review/release-hardening/SUMMARY.md), 75 PASS dan dua suite regresi existing; suite tersebut tidak diulang.

- 17/17 referensi desktop diterapkan, dengan 31 pola route website untuk guru/siswa. Semua pola route dirender dalam pengujian; satu formulir reusable melayani lima jenis data. [Pemetaan](PAGE-MAPPING.md).
- Administrasi, diagnostik, jawaban, rekaman, evaluasi, progres, rekomendasi, pendampingan, profil dan PDF memakai Laravel/database existing. Tidak ada backend bisnis baru, migrasi, atau perubahan DB pengguna.
- Semua perubahan source aplikasi berada di `web`. Mobile dibekukan; 31 route dan 52 MP3 Sofia dipertahankan. [Checksum source/bundle](protection-results.json): 52/52 identik dengan baseline hardening.
- Native ES modules/CSS tanpa dependency npm baru. File utama: `src/app.js`, `ui.js`, `api.js`, `audio.js`, `student.js`, `teacher.js`, `profile.js`, `styles.css`; tooling/build/QA di `tool`, unit test di `test`.
- Dua role backend adalah `guru` dan `siswa`; administrasi dimiliki guru. Tidak dibuat role admin atau registrasi publik yang tidak memiliki kontrak API.

## Hasil

**388 PASS / 0 FAIL otomatis; 5 SKIP** (kelompok keterbatasan lingkungan di bawah). Angka ini hanya pemeriksaan otomatis terstruktur; bukan sertifikasi usability, naturalitas suara, atau pixel-perfect. [Rincian](FUNCTIONAL-QA.md).

- 52/52 MP3 diputar sampai `ended` pada Chrome **dan** Edge. Replay, rapid clicks, single playback, cleanup, private stream dan mikrofon browser diuji.
- 12 pemeriksaan lintas frontend PASS menggunakan bundle Flutter existing yang tidak diubah: upload mobile → penilaian website → hasil mobile; perubahan administrasi dan progres dua arah. [Bukti dan batas](CROSS-PLATFORM-TESTING.md).
- Build statis QA di `web/dist/` berhasil, bundle berfingerprint, dan hasil build benar-benar dirender lewat browser. Build production tanpa URL nyata ditolak sesuai guard. Bukan deployment atau build dengan konfigurasi production pemilik.
- Screenshot aktual, side-by-side, overlay, diff untuk 17 referensi dan contact sheet berada di [visual-qa](visual-qa/). Refinement dilakukan beberapa siklus. **Tidak mengklaim pixel-perfect**; data QA hidup dan field wajib berbeda dari prototipe. [Perbedaan](VISUAL-QA.md).

## Kendala / belum tervalidasi

Lima kelompok SKIP: environment production nyata; keberhasilan generation AI tanpa kredensial; perangkat Android/iOS fisik; Safari/perangkat mobile nyata; audit screen reader lengkap. Recovery AI 503, permission ditolak, offline, 500 dan timeout 30 detik sudah diuji. Dua pasangan warna muted pada acuan visual belum memenuhi AA teks normal; hasil terukur dijelaskan di laporan, tidak disamarkan sebagai PASS.

Hak distribusi voice/output Sofia tetap belum terverifikasi. Retensi pending 30 hari dan pemberitahuan 7 hari tetap **nonaktif**; tidak ada penghapusan otomatis, deployment, atau migrasi database pengguna. Lisensi/hardening mobile tidak diaudit ulang.

Website lokal: **http://127.0.0.1:5174**. Perintah dan konfigurasi: [README](../README.md). QA memakai DB `bacatepat_qa_20261203:3308`; worker Laravel 8009 memisahkan cache QA karena cache worker lama mengandung timer rate-limit guru bertanggal masa depan. Cache lama tidak dihapus; limit dan source keamanan backend tidak diubah.
