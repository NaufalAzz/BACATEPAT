Rekaman pengajar belum tersedia. Folder ini tidak berisi audio dummy.

Simpan rekaman berizin sebagai `a.mp3`–`z.mp3` dan contoh kata sebagai
`a-word.mp3`–`z-word.mp3`. Setelah didengarkan dan disetujui penutur Indonesia,
tambahkan entri pada objek `teacher` di `../catalog.json`, misalnya:

```json
"a": {
  "path": "assets/audio/alphabet/teacher/a.mp3",
  "text": "A",
  "locale": "id-ID",
  "license": "Izin penggunaan dan distribusi dari pengajar ...",
  "reviewed": true
}
```

Rebuild aplikasi. File yang hilang atau gagal diputar otomatis melewati sumber
ini dan menggunakan MP3 bawaan. Jika seluruh sumber lokal gagal, halaman
menampilkan error dan tombol ulangi tanpa fallback otomatis ke browser TTS.
