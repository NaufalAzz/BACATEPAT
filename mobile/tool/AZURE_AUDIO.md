# Audio resmi gratis untuk BACATEPAT

Generator memakai API REST Microsoft Azure Speech, bukan endpoint Edge tidak resmi.
Tidak ada akun, subscription, resource Azure, atau layanan berbayar yang dibuat oleh script.

1. Buat akun Azure milik Anda dan resource **Speech**, pilih pricing tier **Free F0**.
   Jika F0 tidak tersedia, jangan memilih S0 sebagai pengganti.
2. Di resource tersebut, buka **Keys and Endpoint**. Simpan key hanya di environment
   terminal lokal, bukan source code, Flutter, Git, atau chat.
3. Dari folder `mobile`, gunakan PowerShell:

```powershell
python -m pip install imageio-ffmpeg==0.8.2
$env:AZURE_SPEECH_REGION = 'southeastasia' # Harus sama dengan region resource Anda
$env:AZURE_SPEECH_TIER = 'F0'
$speechSecret = Read-Host 'Azure Speech key' -AsSecureString
$env:AZURE_SPEECH_KEY = [System.Net.NetworkCredential]::new('', $speechSecret).Password
python tool/generate_azure_alphabet.py
python tool/validate_alphabet_audio.py
Remove-Item Env:AZURE_SPEECH_KEY
```

`AZURE_SPEECH_TIER` adalah deklarasi operator, bukan verifikasi tier oleh Azure.
Pastikan tier pada portal benar-benar F0. Generator tidak menerima voice alternatif:
harus GadisNeural perempuan, locale id-ID, rate -10%, tanpa perubahan pitch.
Nama huruf memakai mapping bahasa Indonesia dan alias lowercase dalam SSML id-ID.
Tidak ada parameter voice default perangkat atau fallback bahasa Inggris.

Generator melakukan 52 request berurutan, menyimpan hasil ke folder `letters/` dan
`words/`, melakukan decode FFmpeg sebelum mengganti katalog, serta mencatat hash
setiap MP3. Jika unduhan/decode gagal, paket yang sedang dipakai tidak diubah.
Katalog baru mengganti referensi audio lama, tanpa memanggil Azure saat playback.
Pembuatan audio membutuhkan internet; pemutaran aset yang sudah dibundel tidak.

Status saat penambahan generator: kredensial belum tersedia. Belum ada audio Azure
baru yang dihasilkan atau didengarkan. Pengujian generator memakai mock respons;
itu bukan bukti validasi pelafalan. Dengarkan seluruh 52 klip sebelum rilis,
terutama huruf A, E, G, H, I, J, Q, R, U, V, W, X, Y, Z.

Dokumentasi resmi:
- https://azure.microsoft.com/pricing/details/speech/
- https://learn.microsoft.com/azure/ai-services/speech-service/rest-text-to-speech
