# Final Functional & Usability QA — BACATEPAT

Tanggal: 3 Desember 2026, Asia/Jakarta. **Belum siap rilis operasional penuh.** Redesign dan audio terlindungi, tetapi sebagian alur UI masih menggunakan store lokal/simulasi meskipun API backend berfungsi. Tidak ada klaim semua fitur terintegrasi atau kepatuhan aksesibilitas penuh.

Gate audit: **17 PASS / 2 FAIL / 7 SKIP**. Gate adalah kelompok pemeriksaan, bukan penjumlahan unit test, request, dan render yang saling tumpang tindih. [Definisi dan hasil tiap gate](gate-results.json).

- Flutter: **117 tes lulus**, analyzer bersih; baseline sebelumnya 105 lulus. Penyesuaian akhir agar flex hanya berubah pada teks besar diverifikasi ulang lewat **18 tes UI terkait** (overlap, tidak dijumlahkan sebagai tes unik). Tujuh overflow pada skala teks 200% diperbaiki; **248/248** render matriks final lulus.
- Chrome: **31/31** route dirender, **52/52** klip lokal benar-benar diputar hingga selesai. Replay, seleksi cepat, cleanup, filter, login API, offline, timeout 15 detik, HTTP500 yang diinjeksi, dan recovery diuji. Edge juga memutar **52/52** file melalui probe media existing; bukan E2E seluruh UI Edge. Naturalitas suara tidak dinilai ulang.
- API: **92 request** pada alur existing beserta input negatif; ekspektasi positif/negatif lulus. Tiga suite backend existing dan regresi FFprobe juga lulus. Respons 401/403/422 yang memang diharapkan bukan kegagalan tes.
- Build web release dan APK debug berhasil. APK bukan bukti eksekusi perangkat; lihat devices.log. Tidak ada Android/iOS fisik yang diuji.
- **52 SHA-256 Sofia identik** pada source, web bundle, dan APK. Arimo, logo/ilustrasi, token desain, inventaris 31 route, schema, dan database pengguna tidak diubah. Backend hanya menerima perbaikan error FFprobe; tidak ada migrasi baru.

Database uji: MySQL khusus localhost:3308, `bacatepat_qa_20261203`, direktori `.dart_tool/final-qa-mysql`; API uji localhost:8008. Fixture sintetis; tidak ada API AI berbayar dipanggil. Script AI memakai fake HTTP. Tidak ada operasi destruktif pada database pengguna.

Perbaikan: jawaban diagnostik terkunci setelah feedback, label hasil latihan mengikuti skor, hitungan jawaban server dipertahankan, laporan tidak mengasumsikan ID 1, layout menyesuaikan teks 200%, dan FFprobe hilang mengembalikan 503 alih-alih menyalahkan audio pengguna dengan 422.

Penghambat rilis: penyimpanan administrasi UI belum menulis API; diagnostik API belum tersambung ke UI; perekaman/evaluasi UI masih simulasi. Kebutuhan ini bukan regresi visual, tetapi tidak boleh dipasarkan sebagai alur produksi lengkap. Perbaikannya memerlukan penyambungan fitur lintas-modul dan perekaman native, bukan penyesuaian kosmetik QA.

Laporan: [Test results](TEST-RESULTS.md), [Usability](USABILITY-AUDIT.md), [Accessibility](ACCESSIBILITY-AUDIT.md), [Bug report](BUG-REPORT.md), [Regression](REGRESSION-RESULTS.md).
