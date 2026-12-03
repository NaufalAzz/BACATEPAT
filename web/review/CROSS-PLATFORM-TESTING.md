# Sinkronisasi website–mobile

**12 PASS / 0 FAIL**: [alur rekaman](cross-platform-results.json), [administrasi/progres](cross-admin-results.json).

Menggunakan bundle `mobile/build/release-blockers-web` yang sudah ada, tanpa perubahan source, rebuild, route atau audio mobile. Bundle diakses sebagai rendering Flutter pada viewport 390×844; ini **bukan Android/iOS fisik**.

Transport QA CDP mengarahkan request bundle dari worker 8008 ke worker Laravel 8009, yang menjalankan controller/middleware/database **yang sama**, DB QA `bacatepat_qa_20261203:3308`. Respons tidak dimock. Ini memisahkan cache limiter QA lama, tidak melewati authorization atau mengubah production API.

Terbukti melalui UI:

1. Siswa autentikasi dengan akun QA yang sama; penilaian 90/80 dari website tampil pada mobile.
2. Mobile menangkap mic browser, replay, upload aktual dan menunggu guru.
3. Website menampilkan/memutar rekaman mobile privat dan menyimpan penilaian 92/86 serta komentar.
4. Mobile memuat kembali komentar aktual tersebut; progres 89 tampil di website.
5. Perubahan nama siswa melalui form administrasi website tampil pada profil mobile setelah login ulang.
6. Hasil diagnostik yang diselesaikan di website tampil pada kemajuan mobile.
7. Kedua frontend tidak menghasilkan unhandled exception dalam alur tersebut.

Input mikrofon otomatis adalah perangkat sintetis browser QA, bukan suara anak atau penilaian akurasi membaca. Nilai sengaja diisi guru penguji pada data QA; tidak ada skor otomatis simulasi pada alur produksi. Hak akses lintas role/private audio diuji terpisah pada suite website/API. Perangkat fisik dan Safari tetap SKIP; tidak mengulang 130 tes Flutter atau hardening mobile.
