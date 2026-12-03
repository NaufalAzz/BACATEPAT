# System Acceptance

3 Desember 2026. **Internal acceptance lokal: 30 PASS / 0 FAIL. Enam kelompok pemeriksaan tetap SKIP. UAT pengguna nyata BELUM dilakukan. Rilis publik tetap HOLD.**

Baseline website 584 PASS dan mobile release hardening 75 PASS tidak diulang atau dijumlahkan. Pengujian baru berfokus pada penyelesaian tugas dengan fixture QA baru, dua frontend, API Laravel existing dan database `bacatepat_qa_20261203:3308`.

## Hasil aktual

- Website mengirim jawaban pertama; Flutter melanjutkan soal kedua pada attempt yang sama, merekam/replay/mengunggah WAV, lalu website guru menilai. Feedback kembali ke Flutter dan website siswa.
- Rekaman website dinilai melalui UI guru Flutter; feedback/progres tampil kembali di website. Nilai dihitung/disimpan server, bukan respons mock.
- Diagnostik diselesaikan melalui website; hasil server terlihat setelah login Flutter.
- Administrasi website mengubah siswa dan terlihat di Flutter; edit kelas melalui menu Flutter terlihat di website serta pemeriksaan SQL independen. Create/edit/delete kelas kosong QA dan validasi username diuji. Kelas berisi riwayat terlindungi 409.
- Logout UI mencabut token yang tepat (401); login baru mempertahankan hasil. Sesi Flutter lain tetap dapat digunakan.
- Pembatasan role, ownership guru, audio privat/no-store, konflik revisi 409, retry idempotent dan penolakan upload duplikat lulus.

[Skenario/expected/actual](UAT-SCENARIOS.md) · [Lintas platform](CROSS-PLATFORM-RESULTS.md) · [Hasil mentah](results.json).

## Batas penting

“Mobile” dalam eksekusi ini adalah **bundle Flutter Web existing yang dibekukan**, dirender pada Chrome 390×844. Ini bukan bukti Android/iOS native. Mikrofon menggunakan perangkat audio virtual Chrome dengan pipeline MediaStream/PCM/upload aktual, bukan suara manusia atau hardware fisik. Angka penilaian adalah input guru fixture untuk memeriksa formula/sinkronisasi, bukan klaim kemampuan membaca pengguna atau akurasi diagnostik.

Tidak ditemukan bug produk baru yang dapat direproduksi pada skenario ini; **tidak ada perubahan source produk**. SHA-256 **143 file source** website/mobile/backend tetap sama; **52 audio Sofia identik** pada source, bundle website dan bundle Flutter yang diuji. Hanya tooling QA `web/tool/system_acceptance.py` dan laporan dibuat. Tidak ada redesign, build mobile, migrasi, deployment, perubahan DB pengguna atau pengaktifan retensi. Yang dihapus hanya kelas kosong yang baru dibuat oleh tes di DB QA.

Lima SKIP baseline tetap, ditambah sign-off UAT pengguna nyata yang belum tersedia. Hardware/native, Safari, screen reader, production dan keberhasilan AI tidak diklaim PASS. Lisensi output/voice Sofia dan persetujuan kebijakan privasi/retensi tetap menjadi blocker publikasi. [Panduan manual](MANUAL-TESTING-GUIDE.md) · [Release checklist](FINAL-RELEASE-CHECKLIST.md).
