# Sofia audio license audit

Status diperiksa 3 Desember 2026. Tidak meregenerasi, mengganti, memproses atau mengubah 52 MP3.

| Lapisan | Status | Bukti / batas |
| --- | --- | --- |
| Generator Libra-TTS | VERIFIED | Provenance lokal memakai libra-tts 0.1.1, repository [ekambrar100/Libra-TTS](https://github.com/ekambrar100/Libra-TTS); [LICENSE kode](https://github.com/ekambrar100/Libra-TTS/blob/main/LICENSE) Apache-2.0. |
| Model | VERIFIED untuk lisensi yang dipublikasikan | [Ekam/Libra-TTS model card resmi](https://huggingface.co/Ekam/Libra-TTS) menyatakan Apache-2.0. Revisi yang dipakai `a29b9e64155bffd08966f180502ca412cb358c92`; LICENSE/NOTICE lokal dipertahankan. Verifikasi bukan jaminan semua hak pihak ketiga. |
| Voice yang digunakan | VERIFIED untuk identifikasi | Profil bawaan sofia, perempuan, language id/id-ID menurut provenance generator/catalog. Ini identifikasi profil, bukan bukti izin aktor. |
| Hak voice/aktor Sofia | UNCERTAIN | Tidak ditemukan identitas aktor/sumber, perjanjian voice terpisah, atau izin personal yang eksplisit pada model card/README/LICENSE yang diperiksa. Tidak mengasumsikan Sofia sama dengan voice bernama serupa dari provider lain. |
| Dataset/training lineage | UNCERTAIN | Publisher menyatakan distilasi teacher Qwen3-TTS fine-tuned dan >9.000 jam speech teacher. Manifest dataset, lisensi per sumber, exact fine-tuned teacher revision, dan pemetaan sumber Sofia tidak dirinci pada bukti yang diperiksa. Ini bukan dataset yang diperoleh/diolah BACATEPAT. |
| Model dasar Qwen | VERIFIED untuk label lisensi | [Qwen3-TTS-12Hz-1.7B-CustomVoice resmi](https://huggingface.co/Qwen/Qwen3-TTS-12Hz-1.7B-CustomVoice) menyatakan Apache-2.0. Tidak membuktikan izin seluruh fine-tuning corpus atau output Sofia. |
| Distribusi 52 audio hasil sintesis | UNCERTAIN | Tidak ditemukan ketentuan output yang secara eksplisit menetapkan kepemilikan/seluruh izin voice/output pada sumber diperiksa. Penggunaan model Apache tidak otomatis menyelesaikan hak aktor/dataset/output. |
| Clearance rilis publik | BLOCKED | Belum ada bukti independen yang menyelesaikan ketidakpastian tersebut. Ini gate proyek, bukan kesimpulan bahwa upstream melarang distribusi. |

## Provenance dan perlindungan

Sumber lokal: `assets/audio/alphabet/catalog.json`, `NOTICE.txt`, `LICENSE-Libra-TTS.txt`, `DISTRIBUTION.md`; laporan `review/sofia-production/latest.json` mencatat generator 0.1.1/revisi yang sama dan sampel approved. Perbaikan kandidat huruf berikutnya tetap Sofia/model existing. SHA-256 terhadap baseline pengguna membuktikan seluruh 52 aset tetap sama pada tugas ini. Tidak melakukan validasi naturalitas/pelafalan baru atau mengubah approval pendengaran pengguna.

Halaman upstream saat ini diperiksa kembali untuk code/model/lineage. Salinan lisensi/provenance pinned tersimpan lokal; akses URL pinned melalui alat web pada audit sebelumnya gagal. Lisensi saat ini tidak dianggap menggantikan rekaman versi yang dipakai. Model weights dan runtime inference tidak disertakan dalam aplikasi; yang didistribusikan aplikasi adalah klip lokal plus atribusi existing. Lihat [rekaman evidence](license-evidence.json) dan [hash](audio-sha256.json).

## Yang dibutuhkan sebelum clearance

Pemilik perlu memperoleh pernyataan resmi penerbit mengenai izin sumber Sofia/aktor atau synthetic profile, sumber dan izin data/teacher relevan, serta distribusi/komersialisasi output audio oleh aplikasi dan ketentuan atribusi/pembatasannya. Pertimbangkan penilaian legal sesuai yurisdiksi dan tujuan aplikasi anak. Persetujuan kualitas pengguna tidak menggantikan izin tersebut.

Tidak menghubungi penerbit atau mengirim data ke pihak luar pada tugas ini. Tidak menyimpulkan MP3 sebagai Apache-2.0, public domain, bebas klaim atau terlarang. Bila clearance tidak diperoleh, pemilik dapat memilih rekaman manusia dengan release/izin tertulis melalui tugas terpisah; tidak mengganti audio yang sudah disetujui dalam tugas ini.
