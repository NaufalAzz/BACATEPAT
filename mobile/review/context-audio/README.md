# Audit kontekstual — 2 Desember 2026

Status: **empat kandidat tersedia, belum disetujui lewat pendengaran; tidak dipasang ke produksi**. Keluhan B/BI, H/HAHA, K/KA A tetap dianggap belum terselesaikan sampai sampel baru ditinjau. UI utama dan database tidak berubah.

## Temuan yang terbukti

- Sebelum perbaikan, dua `play()` serentak pada `WebAlphabetPlayer` membuat dua elemen media aktif sekaligus di Chrome dan Edge. Bukti: `../context-race-before-{chrome,edge}.json`. Penjagaan request dan pemilik player sekarang mencegah pemutaran lama melanjutkan setelah pembatalan. Ini bug nyata, tetapi bukan bukti bahwa seluruh distorsi pengguna disebabkan bug tersebut; controller halaman sudah memiliki antrean.
- Player sebelumnya memakai URL tetap tanpa fingerprint. Kini hash SHA-256 katalog diteruskan ke URL playback dan preload; preload lama dilepas saat revisi berubah. Alat review memverifikasi byte aktual terhadap hash sebelum memutar. Tidak ditemukan bukti bahwa browser pengguna tertentu benar-benar memakai cache lama. Tab lama tetap perlu memuat ulang build terbaru.
- Service worker build sekarang merupakan stub yang melepas registrasinya, tanpa handler fetch/cache. Tidak ada perubahan service worker atau shell aplikasi pada audit ini. Registrasi pada origin/perangkat pengguna tidak dapat diperiksa dari host ini.
- Player web sekarang menetapkan kecepatan 1 dan volume 1. Listener dilepas saat stop, sumber dihapus dengan `removeAttribute('src')`, lalu media dilepas. Sebelumnya `src=''` juga berpotensi meminta dokumen sebagai sumber media. Android memakai MediaPlayer dan iOS AVAudioPlayer; keduanya menghentikan player sebelumnya sebelum membuat player baru, tanpa pengaturan kecepatan/DSP khusus. Perangkat fisik belum diuji.
- Semua 52 file valid dan hash sesuai katalog. Tidak ditemukan clipping PCM atau lompatan sampel besar. Ada 48 flag jeda panjang; Z dan Zebra juga terlalu pelan menurut ambang audit. Angka ini tidak membuktikan tidak ada noise atau artefak sintesis. Aset tetap dipertahankan untuk review.
- Hasil decode 52 MP3 ke WAV sama persis pada tingkat PCM. Empat MP3 konteks juga identik dengan WAV decode-nya; WAV ekstrak identik dengan rentang PCM sumber yang dipilih. Chrome/Edge dibandingkan dengan FFmpeg memakai PCM RMS, bukan rekaman keluaran speaker.
- Klien edge-tts terpasang meminta sumber MP3 mono 24 kHz/48 kbps. Encoding ulang 128 kbps tidak mengembalikan detail sumber. MP3 ekstrak mengalami kompresi lossy tambahan (SNR terhadap WAV sekitar 26 dB); WAV disertakan untuk mengisolasi pengaruh encoding. Tidak ada bukti bahwa decoder menyebabkan ucapan tambahan atau aksen Inggris.
- Input percobaan lama berupa token terisolasi. Klaim bahwa konteks baru memperbaiki pelafalannya belum dapat dibuat. Raw, hasil pemrosesan lama, konteks utuh, serta hasil ekstraksi tersedia untuk dibandingkan.

## Sampel baru dan backup

`latest.json` menunjuk sesi `20261202T095713531753Z`. Folder `backup/` menyimpan seluruh 52 MP3 dan katalog sebelum percobaan; checksum seluruh aset dan katalog tetap sama setelah generasi dan audit.

Hanya satu sintesis per B/H/K/W: perempuan `id-ID-GadisNeural`, locale id-ID diverifikasi dari daftar voice, rate normal `+0%`, pitch default. Kalimat: `Sekarang kita belajar nama huruf dalam bahasa Indonesia: be. Mari lanjutkan belajar.` Target lain `ha`, `ka`, `we`. Tidak mengulang sweep ejaan/rate sebelumnya, tidak mengganti provider, tanpa retry layanan.

Batas target diusulkan dari WordBoundary dan celah berenergi rendah, bukan memotong berdasarkan durasi tetap. Ekstraksi ditolak bila target ambigu/timing tumpang tindih/tidak ada celah aman. **Timing layanan dan ambang energi tidak menjamin fonem utuh**; tetap dengarkan awal/akhir kata dan kalimat sumber. Tidak memakai gain, normalisasi, fade, denoise, atau time stretch. Pengolahan tersebut tidak dapat memperbaiki kesalahan sintesis.

## Cara review

Dari folder `mobile`:

```powershell
python tool/audio_test_server.py
```

Buka http://127.0.0.1:8767/tool/alphabet_audio_review.html . Harness Flutter sudah dibuild di `build/audio-review/`; bila folder build hilang, buat kembali:

```powershell
flutter build web --target tool/audio_review_player.dart --base-href /build/audio-review/ --output build/audio-review --no-wasm-dry-run
```

1. Dengarkan konteks MP3 dan WAV, lalu ekstrak WAV dan MP3, dengan headphone/volume yang sama. Bandingkan tombol langsung dan player aplikasi.
2. B harus **bé**, H **ha**, K **ka**, W **wé**, masing-masing sekali. Tolak jika ada aksen Inggris, fonem terpotong, kata tambahan, noise, atau suara robotik.
3. Isi nama peninjau, empat kriteria, keputusan, dan catatan perangkat. Unduh JSON hasil review. Data disimpan lokal di browser; tombol persetujuan tidak memasang aset.
4. Bandingkan 52 aset aktif dengan WAV dan backup. Tandai semua cacat pendengaran untuk regenerasi terbatas berikutnya. Jangan menimpa aset hanya berdasarkan tes otomatis.

`tool/generate_context_audio.py` membuat sesi review baru jika dijalankan; jangan mengulang generasi sampai hasil sesi ini didengarkan. `tool/repair_alphabet_audio.py` lama kini juga hanya menghasilkan preview, tanpa memasang pilihannya secara otomatis. Generator Azure tetap tersedia dan tidak dijalankan pada sesi ini. Tidak ada request layanan suara saat playback.

## Pengujian

- 103 tes Flutter lulus, termasuk fingerprint katalog ke player serta regresi fitur existing. `flutter analyze`: tidak ada masalah.
- Build aplikasi web dan harness review berhasil.
- Empat tes Python alur konteks/ekstraksi/penolakan batas tidak aman/preservasi produksi lulus; lima tes audit/pemrosesan/kegagalan layanan juga lulus.
- Chrome dan Edge: probe memeriksa pemutaran langsung vs kelas produksi, MP3 vs WAV, klik cepat, stop, konkurensi, fingerprint yang salah, dan cleanup pagehide. Laporan aktual: `../audio-quality-{chrome,edge}.json`, log `../context-browser-probe.log`.
- Layout alat review 390 dan 1280 px tidak overflow; screenshot di `../screenshots/audio-review-{390,1280}.png`. Ini emulasi viewport browser, bukan pemutaran perangkat mobile fisik.
- Decode otomatis dan pengujian transport tidak menilai naturalitas, aksen, noise perseptual, maupun kualitas speaker. Pengujian Android/iOS fisik dan review pendengaran semua kandidat tetap belum dilakukan.

## Jika konteks Gadis tetap ditolak

Hentikan percobaan Gadis berulang. Alternatif yang dievaluasi dari sumber primer: [Libra-TTS](https://github.com/ekambrar100/Libra-TTS), berlisensi Apache-2.0 menurut repositori dan [model card](https://huggingface.co/Ekam/Libra-TTS), mendukung bahasa Indonesia dan ONNX CPU Windows. Kandidat suara perempuan `sofia`; wajib `lang="id"` karena deteksi otomatis teks Latin memilih Inggris. Belum diinstal atau menghasilkan sampel di host ini; naturalitas Indonesianya belum teruji. Bobot sekitar 1 GB perlu diunduh sekali. Setelah konteks ditolak, buat sampel terbatas terlebih dahulu dan review sebelum mempertimbangkan pergantian paket. Jangan menyimpulkan lebih natural dari klaim repositori.

Izin redistribusi keluaran Microsoft Edge masih belum terverifikasi; lisensi library bukan lisensi voice/output. Lihat `assets/audio/alphabet/README.md`. Tidak ada layanan berbayar ditambahkan.
