# Responsive Results

Build statis QA dirender dengan Chrome dan Edge aktual lewat CDP. Satu logical CSS pixel per device pixel; bukan emulator Flutter atau perangkat fisik.

| Browser | Viewport yang diuji |
|---|---|
| Chrome | 1920×1080, 1440×900, 1366×768, 1280×720, 1024×900, 768×1024, 360×844, 390×844, 430×932 |
| Edge | 1440×900 dan 390×844 pada semua kelompok route yang sama |
| Comparison PNG | 1440×1200, sesuai 17 referensi |

Seluruh 31 pola route mendapat coverage render/geometry; formulir reusable juga diuji untuk siswa, kelas, materi, soal, dan diagnostik. Bukti: [checks.json](checks.json) dan [interactions.json](interactions.json), tiap assertion mencatat route/viewport/lebar dokumen dan kontrol di luar viewport.

Perbaikan terukur:

- Nama kelas panjang tadinya keluar dari tile dan menimpa judul. Tile kini memakai ellipsis; nama lengkap tetap ada pada teks di sampingnya.
- Filter kelas panjang kini tidak membungkus kata secara sempit; scrolling horizontal terkurung pada strip filter.
- Tombol Tambah tidak menyusut menjadi dua baris. Input search menyusut secara fleksibel; pada ponsel dapat membentuk baris baru.
- Tombol Tambah kelas memenuhi lebar daftar seperti referensi. Tabel tetap dapat di-scroll di kontainernya; kartu/form satu kolom pada mobile browser dan navigasi menjadi bottom bar existing.
- Dialog profil diuji pada seluruh sembilan viewport Chrome dan dua viewport Edge. Bounds dialog berada di viewport; Escape dan pemulihan fokus bekerja.
- Ilustrasi alfabet diperiksa lagi pada sembilan viewport setelah koreksi ukuran/posisi terakhir.

Tidak ditemukan overflow dokumen atau kontrol di luar viewport pada pemeriksaan akhir. Pengecualian yang disengaja: isi strip filter, tab rekaman dan tabel memiliki scrolling internal. Assertion ini tidak mendeteksi semua kemungkinan overlap antar-glyph; review visual 17 halaman melengkapi pemeriksaan geometrinya. Tidak mengklaim validasi seluruh perangkat atau seluruh skala teks. Safari dan browser ponsel fisik tetap SKIP.
