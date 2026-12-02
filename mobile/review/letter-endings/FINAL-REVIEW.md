# Review akhir C/E/M/X/Y

**Status terbaru: kelima pilihan pengguna telah dipasang; seluruh 26 huruf aktif.**
Pilihan: C revisi 1 Kandidat WAV, E revisi 1 WAV mentah model, M revisi 2
Kandidat WAV, X revisi 2 Kandidat WAV, Y revisi 1 Kandidat WAV.
Lihat [hasil pemasangan dan pengujian](FINAL-INSTALL.md), atau
[dengarkan produksi final](http://127.0.0.1:8767/tool/alphabet_audio_review.html).

## Arsip pemeriksaan sebelum pengguna menentukan pilihan

Status: **pemilihan dan pemasangan ditahan karena pelafalan belum dapat dipastikan**.
14 kandidat tersedia, semuanya Libra-TTS Sofia berbahasa Indonesia. Tidak ada
regenerasi, kandidat yang dipilih secara spekulatif, atau penggantian produksi.
Lingkungan pengujian dapat memverifikasi decode/playback, tetapi pemeriksaan
tersebut tidak menilai ketepatan fonem atau naturalitas lewat pendengaran.

[Buka pembandingan produksi, MP3, dan WAV](http://127.0.0.1:8767/tool/alphabet_audio_review.html).
Kelima huruf ada di bagian paling atas. Gunakan ID kandidat berikut saat
mencatat pilihan; tabel ini tidak mengurutkan kualitas kandidat.

| Target wajib | Kandidat tersedia: input / instruksi artikulasi |
|---|---|
| C: Ce dengan konsonan C Indonesia, bukan Se | `c-revision-1`: ce / default; `c-revision-2`: ce / clear and informative; `c-revision-3`: cé / clear and informative |
| E tanpa tambahan H | `e-revision-1`: e / clear and informative; `e-revision-2`: é / clear and informative; `e-revision-3`: e / calm, factual narration |
| M: Em dengan vokal awal jelas | `m-revision-2`: ém / clear and informative; `m-revision-3`: èm / default |
| X: Eks sekali, bukan Ekses | `x-revision-1`: eks / clear and informative; `x-revision-2`: éks / clear and informative; `x-revision-3`: èks / calm, factual narration |
| Y: Ye bulat, tanpa intonasi bertanya | `y-revision-1`: ye / clear and informative; `y-revision-2`: yé / calm, factual narration; `y-revision-3`: yè / clear and informative |

`m-revision-1` ditahan: durasi mentah 0,16 detik. Tidak dihitung sebagai kandidat
layak dan tidak dicoba ulang. Ejaan input maupun instruksi model tidak menjadi
bukti bahwa pelafalan hasilnya benar.

Pemeriksaan ulang saat finalisasi: 14 MP3 kandidat tanpa clipping atau lonjakan
sampel besar terukur; RMS aktif −21,45 sampai −21,44 dBFS. Semua fingerprint
kandidat, WAV, grafik, 52 aset produksi dan bundle web cocok. Lima tes terkait
pemasangan terbatas, checksum, rollback, dan batas generasi lulus. Build serta
pengujian browser tidak diulang karena tidak ada perubahan aplikasi/aset/player;
hasil pengujian sebelumnya tercatat di `FIVE-REVISIONS.md`.

21 huruf disetujui, 26 contoh kata dan kelima aset produksi tertunda tetap
byte-identik. Fingerprint produksi tetap
`2abf7aadbc93ad9433c4efceecc57d0087dca419c93abdef128638133d0636a2`
(SHA-256 katalog). Backup lengkap tetap tersedia dalam
`20261202T121454839217Z-revisions/backup/`; tidak ada pemasangan sehingga tidak
ada fingerprint baru yang diterbitkan. Single playback tidak diubah.

Untuk menyelesaikan pemasangan, diperlukan hasil pendengaran yang menentukan
satu ID kandidat per huruf dan mengonfirmasi target di atas, kejernihan,
naturalitas serta intonasi konsisten. Form review menyediakan ekspor JSON yang
terikat checksum; belum ditemukan ekspor tersebut di workspace saat pemeriksaan.
