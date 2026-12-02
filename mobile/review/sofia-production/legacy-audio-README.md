# Audio Kenali Huruf

**Status terbaru:** pengguna menolak seluruh percobaan Edge/GadisNeural.
Provider tersebut tidak dipakai untuk generasi baru. Tujuh sampel Libra/Sofia
tersedia di `review/alternative-audio/` untuk persetujuan pendengaran.
Paket produksi di folder ini belum diganti sesuai instruksi pengguna.
Lihat `review/alternative-audio/README.md` untuk sumber, lisensi, review,
hasil uji, serta jalur impor 52 rekaman manusia.

Target paket: 52 MP3 lokal dengan satu voice perempuan id-ID-GadisNeural,
rate per klip, pitch default (+0Hz). Nama huruf dan contoh kata dipisahkan:
letters/a.mp3–z.mp3 dan words/a.mp3–z.mp3. Kapital/kecil memakai audio yang sama.
Katalog mencatat teks, voice, locale, parameter, durasi, hash, dan sumber.
Status hasil pemeriksaan aktual dicatat di review/kenali-huruf.md.

Status terbaru: pengguna menolak pelafalan B/H/K dari percobaan sebelumnya.
Lihat `review/context-audio/README.md` untuk audit, bug playback yang diperbaiki,
dan empat kandidat kontekstual baru yang belum dipasang ke produksi.
Seluruh 52 MP3 dan katalog dipertahankan dari snapshot sebelum audit ini.

Riwayat: B/H/W/K memakai kandidat fonetik bé/ha/wé/ka tanpa
titik pada rate 0%; 48 aset lain tetap dipertahankan. Katalog mengizinkan
rate 0%, -5%, -10% untuk pembandingan. Pilihan ini belum disahkan melalui
pendengaran manusia. Backup lengkap, 24 sampel dan alat review tersedia di
review/audio-quality/README.md. Regenerasi terarah memakai
`python tool/repair_alphabet_audio.py`; generator paket penuh di bawah akan
mengganti seluruh 52 klip dan bukan perintah untuk koreksi terarah.

## Regenerasi tanpa akun

Dari folder mobile, gunakan Python 3.10+:

    python -m pip install -r tool/requirements-audio.txt
    python tool/generate_neural_alphabet.py --check-only
    python tool/generate_neural_alphabet.py
    python tool/validate_alphabet_audio.py

Preflight memeriksa locale/gender voice dan menghasilkan lima sampel di
review/audio-samples tanpa mengganti aset aplikasi. Generasi penuh mengulang
preflight, memeriksa 52 hasil decode, lalu mengganti katalog dan menghapus paket
lama yang mencampur GadisNeural dengan eSpeak. Jika layanan menolak, timeout,
voice tidak tersedia, atau MP3 tidak valid, generator berhenti dan melaporkan
error tanpa mengganti paket lama; tidak memakai proxy, voice lain, atau provider
pengganti. Tidak ada API key, akun Azure, atau layanan berbayar yang ditambahkan.
Generator Azure resmi tetap tersedia: tool/generate_azure_alphabet.py dan
tool/AZURE_AUDIO.md. Entry point generate_alphabet_audio.py tetap memakai Azure.

edge-tts tidak menerima SSML kustom. Generator memakai nama huruf Indonesia
lowercase (termasuk Ki, Ve, We, Eks, Ye, Zet) dan voice id-ID yang diverifikasi,
bukan alfabet Inggris atau default perangkat. Karena SSML/phoneme tidak dapat
diatur secara bebas, validasi pelafalan dengan mendengarkan seluruh 52 klip tetap
wajib sebelum rilis. Pemeriksaan decode/hash bukan validasi pendengaran.
humanListeningReview tetap false sampai ada peninjau manusia.

## Pemutaran

Aplikasi hanya memutar aset lokal; tidak menghubungi Edge/Azure saat tombol
ditekan dan tidak otomatis menggunakan browser/Google TTS. Katalog menolak
profile voice, locale, gender, rate atau pitch yang berbeda. Preload web dibatasi
tiga nama huruf terdekat. Tidak ada autoplay. Replay, pergantian materi, halaman
tertutup, dan cleanup menghentikan audio sebelumnya. Android/iOS tetap memakai
MediaPlayer/AVAudioPlayer.

## Ketentuan dan distribusi

Pemeriksaan sumber dilakukan 2 Desember 2026:
- edge-tts adalah klien pihak ketiga untuk layanan online Microsoft Edge, bukan
  API Azure resmi dengan kontrak layanan aplikasi.
- Lisensi kode library (LGPLv3, dengan bagian srt.py berlisensi MIT) tidak dengan
  sendirinya memberikan lisensi atas audio keluaran atau suara Microsoft.
- Dokumentasi fitur Read Aloud dan Microsoft Services Agreement yang diperiksa
  tidak memberikan kepastian izin redistribusi audio Edge untuk aplikasi ini.
  Hak distribusi publik/komersial paket ini belum terverifikasi; jangan menandai
  aset sebagai berlisensi terbuka atau siap distribusi hanya karena unduhannya
  berhasil. Minta konfirmasi tertulis Microsoft atau gunakan rekaman/aset yang
  memiliki izin sesuai sebelum distribusi publik.
- Layanan dapat berubah, dibatasi, atau dihentikan. Generator tidak mencoba
  melewati pembatasan layanan. Playback aset yang sudah ada tetap lokal.
- Halaman terms-of-use Edge tidak dapat diakses saat pemeriksaan; ini tidak
  dianggap sebagai pemberian izin.

Sumber:
https://github.com/rany2/edge-tts
https://raw.githubusercontent.com/rany2/edge-tts/master/LICENSE
https://www.microsoft.com/en-us/edge/features/read-aloud
https://www.microsoft.com/en-us/servicesagreement
