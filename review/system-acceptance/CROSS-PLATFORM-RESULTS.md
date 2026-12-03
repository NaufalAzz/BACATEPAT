# Cross-Platform Results

## Lingkungan dan kontrak bukti

- Website: build statis QA existing di `http://127.0.0.1:5175`, fingerprint kode `2b0cea61dfc6a9b2`.
- Flutter: bundle existing `mobile/build/release-blockers-web`, disajikan read-only pada port 8767, Chrome 390×844. Tidak rebuild, tidak mengubah Dart, desain atau asset.
- Backend bisnis: Laravel existing pada worker QA 8009. Proxy website dan request Flutter sama-sama menuju worker ini. CDP hanya mengarahkan URL API 8008 yang tertanam pada bundle QA ke 8009; **tidak mengganti respons bisnis**.
- Database: hanya MySQL `bacatepat_qa_20261203`, port 3308. Header worker QA dan `SELECT DATABASE()` diverifikasi sebelum membuat fixture. SQL independen dipakai untuk bukti persistensi.

## Round trip aktual

| Skenario | Hasil |
|---|---|
| Website → Flutter, latihan belum selesai | Jawaban MC pertama tersimpan; Flutter melanjutkan soal 2/2. Tidak membuat attempt tambahan. X01 PASS. |
| Flutter rekaman → guru website → hasil Flutter | WAV ditangkap, diputar dan diunggah lewat UI Flutter; pending teacher; website memutar privat dan menilai; komentar unik terlihat di Flutter. X02/T01/X03 PASS. |
| Website rekaman → guru Flutter → hasil website | Website menangkap/replay/upload; guru memilih rekaman lewat antrean horizontal Flutter dan menyimpan evaluasi; feedback baru terlihat di website siswa. S05/X04/X05 PASS. |
| Diagnostik website → progres Flutter | Empat jawaban UI dikirim; server menghasilkan 100; Flutter memuat hasil setelah login baru. S06/X06 PASS. |
| Administrasi website → Flutter | Nama siswa diedit melalui form website, lalu terlihat di profil Flutter setelah login. A03 PASS. |
| Administrasi Flutter → website | Nama kelas diubah dari menu Aksi kelas → Ubah kelas; website dan SQL membaca nama baru. A07 PASS. |
| Logout/relogin dan refresh data | Token logout ditolak 401; login baru masih mempunyai dua sesi lengkap serta feedback; sesi Flutter lain tetap berfungsi. S07/S08 PASS. |
| Konflik/retry/duplikasi | Revisi stale yang mengubah nilai ditolak 409; payload identik tidak menambah revisi; repeat finish tidak menduplikasi hasil; upload ke soal completed ditolak 409. SEC03–SEC05 PASS. |

## Data final yang diperiksa

[Data integrity](data-integrity.json) memuat ID fixture tanpa password/token. Dua practice attempt: `904040` dan `904041`; recording `908016` dan `908017`; diagnostic attempt `900922`.

- Practice pertama: MC 100 dan mean oral 90 menghasilkan 95. Setelah pengujian revisi ketepatan 94/kelancaran 90, mean oral 92 dan nilai akhir menjadi **96**. Ini perubahan yang disengaja dalam QA, bukan ketidaksinkronan.
- Practice kedua: MC 100 dan mean oral 84 menghasilkan **92**.
- Diagnostik: **100**, status completed. Fixtures menguji kontrak scoring, bukan validitas pedagogis instrumen.
- Satu akun siswa, dua practice attempt, satu recording per attempt. Pengulangan upload mengembalikan 409 dan jumlah row tetap.

Guru kedua dibuat sebagai fixture ownership khusus pada DB QA, memakai role `guru` existing. Karena tidak tersedia endpoint pendaftaran guru, bootstrap fixture menyalin hash akun guru demo di DB QA; tidak ada role baru, kredensial production atau perubahan schema. Operasi bisnis setelah bootstrap menggunakan API aktual.

## Batas coverage

Belum menguji native platform channel, microphone fisik, background/force-kill, iOS/Safari, latency jaringan nyata atau race server multi-worker. Konflik yang diuji adalah request stale berurutan dan retry nyata, bukan load/concurrency certification. Navigasi Flutter memakai helper QA untuk masuk route dan interaksi pointer/keyboard nyata untuk tugas; discovery oleh pengguna belum terbukti. Tombol simulasi pada bundle dokumentasi tidak dipakai untuk menghasilkan jawaban, rekaman atau penilaian.

Bukti: [scenarios.json](scenarios.json), [HTTP status/method/path tanpa token](http-evidence.json), [proteksi source/audio](protection.json). Tidak ada screenshot massal baru.
