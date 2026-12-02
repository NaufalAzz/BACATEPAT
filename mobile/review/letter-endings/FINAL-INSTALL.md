# Lima huruf final terpasang

Sumber sesuai review pendengaran pengguna:

| Huruf | Kandidat | Sumber |
|---|---|---|
| C | revisi 1 | Kandidat WAV |
| E | revisi 1 | WAV mentah model |
| M | revisi 2 | Kandidat WAV |
| X | revisi 2 | Kandidat WAV |
| Y | revisi 1 | Kandidat WAV |

Sofia dan bahasa Indonesia tetap. Tidak ada sintesis ulang. MP3 mono 24 kHz,
160 kbps di-encode dari sumber WAV yang dipilih; E mendapat gain konstan
−4,12 dB untuk menyelaraskan volume. Tidak ada trimming, pitch/rate processing,
denoise atau kompresi dinamis. Konversi MP3 bersifat lossy; persetujuan pengguna
berasal dari WAV sumber, bukan klaim pendengaran baru atas encoding final.

Backup 52 aset dan katalog, MP3 staging, WAV decode, sumber/hash pilihan serta
receipt: `20261202T124007728684Z-final-install/`. Indeks:
`final-install-latest.json`. Tepat lima aset produksi diganti, 47 klip lainnya
beserta metadata tetap identik. Katalog mencatat 26 persetujuan huruf, pending
kosong; status kata tidak ditandai sebagai persetujuan huruf. SHA-256 dan bundle
web diperbarui. Source player dan single playback tidak diubah.

Hasil aktual: empat tes Python pemasangan/checksum/rollback/status persetujuan
dan 13 tes Flutter audio lulus. 52 MP3 terdecode, fingerprint 52 file bundle
cocok. Build web berhasil. Chrome/Edge masing-masing 20 pemutaran langsung dan
player produksi, 10 decode MP3/WAV; replay, klik cepat, hash mismatch dan
cleanup lulus, maksimal satu audio aktif, tanpa network error. Tes otomatis
tidak mengukur naturalitas; pemilihan sumber mengikuti pendengaran pengguna.
Perangkat mobile fisik tidak diuji. UI utama, database dan fitur lain tidak berubah.

[Review produksi final](http://127.0.0.1:8767/tool/alphabet_audio_review.html)
memuat MP3/WAV produksi di kartu kandidat yang dipilih. Reload aplikasi untuk
memuat katalog baru. Jika server belum aktif, jalankan dari `mobile`:
`python tool/audio_test_server.py`.

Laporan: `../final-letter-install-tests.log`, `../final-letter-flutter-tests.log`,
`../final-letter-validation.log`, `../final-letter-build.log`,
`../final-letters-{chrome,edge}.json`, `../five-letter-revision-verification.json`.
