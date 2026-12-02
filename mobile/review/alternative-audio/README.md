# Sampel alternatif Kenali Huruf

**Pembaruan:** pengguna telah menyetujui tujuh sampel dan pemasangan seluruh 52
klip Sofia sudah dilakukan. Lihat `../sofia-production/RESULTS.md`. Uraian di
bawah menyimpan riwayat tahap sampel; paket lengkap tetap belum direview manusia.

Status: tujuh kandidat **Libra-TTS / Sofia** tersedia, belum disetujui lewat pendengaran. Tidak ada aset produksi atau katalog yang diganti. Percobaan Edge/GadisNeural dihentikan; paket lama tetap utuh karena pengguna meminta sampel disetujui sebelum penggantian.

## Sumber dan izin

[Libra-TTS](https://github.com/ekambrar100/Libra-TTS) dan [model Ekam/Libra-TTS](https://huggingface.co/Ekam/Libra-TTS) menyatakan lisensi Apache-2.0, mendukung bahasa Indonesia secara eksplisit dan suara perempuan Sofia. Ini model multilingual dengan dukungan Indonesia, bukan model khusus monolingual Indonesia. Kualitas Indonesia model tidak disimpulkan dari klaim repositori. Salinan lisensi kode tersedia di `LICENSE-Libra-TTS.txt`; sumber/model/version tercatat di manifest. Tidak memakai Azure, Google, Edge, browser TTS, akun berbayar, atau kartu kredit.

Paket Python `libra-tts[onnx]` 0.1.1 dipasang terisolasi di `.dart_tool/libra-python`; bobot tersimpan di `.dart_tool/libra-models`. Tidak ada dependency aplikasi ditambahkan. Generasi memakai ONNX CPU, satu voice `sofia`, `lang="id"`, seed 0 dan prosodi default. **Wajib bahasa id**: default auto pada teks Latin model ini memilih Inggris. Playback hanya membaca file lokal, tidak memanggil model atau API.

Manifest `latest.json` menunjuk sesi final `20261202T110433896721Z`, revisi model `a29b9e64155bffd08966f180502ca412cb358c92`. Sampel: B (`bé.`), H (`ha.`), K (`ka.`), W (`wé.`), Buku, Kucing, Hujan. Setiap sampel menyimpan WAV float32 24 kHz asli dan MP3 192 kbps hasil satu encoding. Tidak ada perubahan pitch/tempo/gain, trimming, denoise, atau filter tambahan. Model memiliki logika penghentian jeda bawaannya; script tidak memotong fonem. Backup seluruh 52 MP3 dan katalog ada di `backup/` sesi. Checksum produksi sama sebelum/sesudah generasi.

Ada satu sesi awal terputus ketika generasi belum lengkap; folder tersebut dipertahankan sebagai riwayat, bukan kandidat final. `latest.json` hanya menunjuk sesi final tujuh sampel.

## Review

Server review: `python tool/audio_test_server.py` dari folder `mobile`, lalu buka:

http://127.0.0.1:8767/tool/alphabet_audio_review.html

Sampel baru berada di paling atas. Bandingkan MP3, WAV sumber, dan aset lama melalui tombol langsung maupun kelas player aplikasi. Arsip Gadis disimpan dalam bagian tertutup dan tidak diregenerasi. Isi nama, konfirmasi pelafalan sekali/tanpa aksen atau suara tambahan/jernih, lalu simpan penilaian dan unduh JSON. Hasil terkait hash file, sehingga penilaian lama tidak menyetujui file baru. Persetujuan pada alat review **tidak otomatis memasang aset**.

Target B **bé**, H **ha**, K **ka**, W **wé**, masing-masing sekali. Tolak pengulangan, bunyi tambahan, suara pecah/robotik, dan artikulasi tidak jelas. Tes decode/playback bukan validasi naturalitas atau pelafalan. Jangan generate ulang 52 atau mengganti profil katalog produksi sampai pengguna menyetujui tujuh sampel ini. Setelah itu, seluruh 52 perlu dibuat dengan Sofia yang sama dan ditinjau kembali.

Untuk regenerasi sampel (hanya bila diperlukan, bukan mengulang percobaan otomatis):

```powershell
$env:PYTHONPATH="$PWD/.dart_tool/libra-python;$PWD/.dart_tool/audio-python"
python tool/generate_alternative_audio.py
```

Bobot perlu internet hanya saat unduhan pertama. Jalur unduhan HTTPS biasa dipakai tanpa Xet. Tidak ada perpindahan provider atau fallback ketika generasi gagal.

## Rekaman manusia bila sampel ditolak

`tool/import_human_alphabet.py` menyiapkan **52 rekaman asli** untuk review tanpa mengganti produksi. Gunakan satu pengajar perempuan Indonesia, pengucapan huruf sekali, dan contoh kata terpisah. Siapkan folder `letters/a.wav`–`z.wav`, `words/a.wav`–`z.wav` (FLAC/MP3 juga diterima, tepat satu format per nama), `speaker.json`, serta bukti izin rekaman. Daftar pengucapan/file: `../human-audio/recording-list.csv`. Contoh metadata: `../human-audio/speaker.example.json`; isi persetujuan hanya bila benar-benar ada izin.

```powershell
python tool/import_human_alphabet.py C:/path/rekaman-pengajar
```

Importer memeriksa kelengkapan 52 file, speaker perempuan, locale, izin, bukti lisensi, decoding, silence, clipping dan durasi. Sumber asli disalin, WAV decode dan MP3 lokal disiapkan tanpa filter; MP3 sumber tidak dikompresi ulang. File gagal tetap dilaporkan, bukan diganti suara sintetis. Metadata speaker merupakan pernyataan pengimpor, bukan verifikasi biologis/pendengaran otomatis.

Setelah impor, buka alat review dengan `?source=human`. Semua 52 tetap memerlukan review pendengaran. Tidak ada audio dummy dibuat untuk mengisi kekurangan.

## Hasil pengujian

Empat tes Python dan 29 tes Flutter terkait lulus; build harness web berhasil. Chrome dan Edge masing-masing menyelesaikan 28 pemutaran tujuh sampel MP3/WAV melalui pemutar langsung dan kelas produksi, 14 decode, replay/stop, penolakan hash salah, penolakan persetujuan tanpa peninjau, serta cleanup pagehide. Maksimal satu audio aktif. Layout alat review 390/1280 px tidak overflow. Tidak ada network loading failure yang tercatat.

Laporan aktual ada di `../alternative-python-tests.log`, `../alternative-flutter-tests.log`, `../alternative-review-build.log`, `../alternative-browser.log`, dan `../alternative-{chrome,edge}.json`. Tes alur Python menggunakan sinyal sintetis sementara; file uji tidak masuk aset/sampel review. Laporan browser memakai tujuh sampel model yang benar-benar dihasilkan. Tidak ada review pendengaran, capture speaker, atau tes perangkat Android/iOS fisik yang diklaim. Aplikasi utama, database, player produksi dan perbaikan double playback tidak diubah pada putaran ini; build aplikasi utama dan seluruh suite regresi tidak dijalankan ulang.
