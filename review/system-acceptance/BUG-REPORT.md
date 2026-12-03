# Bug Report

**Bug produk baru yang terbukti: 0. Perbaikan source produk: 0.** Ini hanya kesimpulan untuk skenario internal yang dijalankan, bukan pernyataan seluruh sistem bebas bug. Native/hardware/AT dan pengguna nyata belum tervalidasi.

## Investigasi kegagalan harness

| Temuan | Akar masalah yang dibuktikan | Tindakan / hasil |
|---|---|---|
| Resume Flutter timeout | Helper mencari “Latihan 2 dari 2”; rendering beku menampilkan “Latihan membaca” dan “2 dari 2” terpisah. API resume 200, jawaban pertama sudah tersimpan. | Locator disesuaikan dengan rendering aktual; X01 lulus. [State/request](resume-investigation.json). |
| Route guru kembali ke pembuka | Argumen helper yang benar `guru`, bukan `guru:900001`. | Mengikuti kontrak tooling existing; login guru aktual dan antrean tampil. |
| Rekaman baru tidak dapat diketuk helper | Rekaman berada pada x=2302 di antrean horizontal. Helper lama hanya men-scroll vertikal. | Gesture horizontal nyata digunakan; rekaman dipilih dan dinilai, X04 lulus. Bukan kontrol mati. |
| Login berulang mendapat 429 | Pergantian akun otomatis melampaui throttle login yang memang berlaku. | Bounded wait/retry melalui UI; rate limit tidak diubah. Login berikutnya dan persistensi lulus. |
| Form root tidak kembali setelah simpan | Helper membuka form sebagai root tanpa stack sebelumnya; DB sudah tersimpan, sedangkan assertion mengharapkan `maybePop()` menghilangkan root. | Diulang lewat menu kelas normal; simpan kembali dan A07 lulus. Tidak mengklaim cold deep-link/restart native sudah tervalidasi. |

Kegagalan tersebut tidak ditandai sebagai PASS pada run awal. Hasil akhir baru dicatat setelah skenario terkait benar-benar dijalankan ulang atau dilanjutkan dari checkpoint server yang sudah tersimpan. Riwayat awal tersedia di [harness-attempts.json](harness-attempts.json); [failure-state.json](failure-state.json) adalah state investigasi, bukan screenshot final atau hasil UAT pengguna.

## Severity dan risiko tersisa

- Tidak ada Critical/High bug produk baru yang direproduksi pada scope lokal ini.
- **Watch item usability:** antrean panjang memerlukan swipe horizontal. Gesture berfungsi, tetapi discoverability/akses keyboard dan assistive technology pada perangkat nyata memerlukan UAT. Tidak mengubah desain berdasarkan dugaan.
- **Belum diuji:** cold deep-link, force-kill/restart native, permission/hardware/interupsi audio, Safari, dan audit screen reader lengkap. Panduan manual mencakupnya.
- **Blocker rilis, bukan bug lokal baru:** clearance hak distribusi Sofia, kebijakan privasi/retensi pemilik, hosting/HTTPS/kredensial/signing production serta formal user acceptance.

Tidak mengubah backend, database pengguna, UI/teknologi/business logic, 31 route masing-masing frontend atau 52 MP3 untuk memperbaiki asumsi test helper.
