# Manual Testing Guide

Pengujian ini **belum dijalankan**. Gunakan staging/QA yang disetujui, akun demo terpisah per role dan data tanpa identitas sensitif. Jangan memakai DB pengguna, kredensial palsu, pembelian hosting/AI, atau mengaktifkan penghapusan otomatis. Rekaman anak memerlukan persetujuan yang sesuai kebijakan pemilik sebelum melibatkan peserta.

## L01: Production/hosting nyata

Pemilik menyiapkan URL HTTPS, CORS/origin, secret melalui mekanisme deployment, DB account terbatas, storage privat, backup/restore dan monitoring. Jalankan login kedua role, upload/playback privat, report dan error recovery lewat endpoint aktual. Coba URL rekaman anonim dan akun tidak berwenang; harus ditolak. Verifikasi private/no-store/nosniff. Jangan mempublikasikan sebelum gate legal/privasi ditutup. Lokal hanya membuktikan negative configuration guard baseline; DNS/TLS/operasional belum diuji.

## L02: AI berhasil

Hanya setelah provider/kredensial dan izin biaya tersedia. Buat satu request materi/soal pada QA, periksa queued/loading, hasil aktual, validasi guru sebelum aktivasi, serta kegagalan/timeout/retry tanpa data palsu. Jika fitur AI tidak masuk scope rilis, pemilik harus menetapkan scope dan ekspektasinya; jangan mengklaim generation berhasil dari respons 503.

## L03: Android/iOS fisik

ADB saat ini kosong; Windows tidak menyediakan pengujian iOS. Setelah perangkat tersedia:

1. Instal artefak QA yang diketahui provenance/config-nya. APK debug bukan APK distribusi. Untuk iOS gunakan build/signing resmi yang disediakan.
2. Login siswa, buka dashboard/materi, putar huruf/kata, replay dan klik cepat. Pastikan tidak bertumpuk dan berhenti ketika pindah halaman.
3. Mulai latihan; pindah platform sesudah satu jawaban, lalu lanjutkan tanpa kehilangan jawaban atau membuat attempt duplikat.
4. Uji permission mikrofon pertama kali, ditolak, ditolak permanen, mikrofon tidak tersedia; kembali mengizinkan melalui pengaturan. UI harus menjelaskan recovery.
5. Rekam suara manusia, stop, replay, cancel/rekam ulang, lalu kirim. Pastikan benar-benar terdengar dan file terunggah; jangan menyimpulkan kualitas dari tone perangkat virtual Chrome.
6. Uji telepon/notifikasi, background/foreground, lock screen, pergantian route, force-kill dan restart. Audio/mikrofon harus berhenti sesuai lifecycle; hasil server tetap tersedia setelah login.
7. Guru memutar rekaman, memberi nilai/komentar/saran; siswa membaca hasil di kedua frontend. Uji revisi dari dua sesi, reload saat 409, dan retry setelah jaringan pulih.
8. Uji tautan/deep-link ketika belum login, cold start dan form edit yang masuk lewat navigasi normal. Periksa safe area, keyboard, orientasi serta akses storage/backup sesuai baseline.

## L04: Safari dan browser ponsel nyata

Pada Safari iOS/macOS serta Chrome/Edge Android yang didukung: ulangi login, local MP3, permission, capture/replay/upload, navigasi saat media aktif, refresh dan reconnect. Periksa Web Audio/media autoplay yang membutuhkan gesture, decode WAV/MP3, safe area, scrolling dialog/tabel/antrean serta keyboard layar. Mengubah user-agent Chrome tidak dianggap pengujian Safari.

## L05: Pembaca layar dan aksesibilitas manual

Gunakan NVDA/Narrator pada desktop dan TalkBack/VoiceOver pada perangkat. Jalankan semua task utama dengan keyboard/AT: skip link, navigasi, filter, kartu huruf, status audio, consent, recording, form error, antrean horizontal, dialog/Escape, penilaian dan logout. Uji focus order/return, pengumuman state, zoom/text scaling dan reduced motion. Dua token muted sudah diperbaiki pada baseline; periksa seluruh pasangan warna dan non-text contrast sebelum klaim AA penuh.

## L06: UAT pengguna nyata

Libatkan siswa/pembelajar pemula, guru, dan pengelola yang memakai fungsi administrasi guru. Jangan membuat role admin fiktif. Peserta perlu menjalankan S01–S08, T01–T02 dan A01–A07 yang relevan melalui navigasi biasa, tanpa bantuan `docNavigate` atau pengetahuan selector.

Catat untuk setiap task: ID peserta anonim, role, perangkat/browser/build, expected/actual, berhasil/tidak, bantuan yang dibutuhkan, kesalahan/recovery, kejelasan status dan komentar peserta. Waktu tugas boleh diukur saat sesi; belum ada angka hasil yang diisi. Guru juga menilai kesesuaian materi/diagnostik dan kejelasan rekaman secara pedagogis, terpisah dari keberhasilan API.

Template sign-off belum diisi:

| Peserta/role | Task | Expected | Actual | PASS/FAIL | Temuan/severity | Keputusan/tanggal |
|---|---|---|---|---|---|---|
| Belum dilaksanakan | — | — | — | SKIP | — | Belum disetujui |

Usulan gate untuk disahkan pemilik: task kritis selesai, tidak ada Critical/High yang belum ditangani, pengecualian disetujui tertulis, dan peserta/pemilik memberi sign-off. Tidak ada sign-off atau kepuasan pengguna yang direkayasa.
