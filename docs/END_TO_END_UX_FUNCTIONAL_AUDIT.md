# BacaTepat: Audit End-to-End Functional dan UX Flow

Tanggal audit: **29 November 2026, Asia/Jakarta**. Acuan kebutuhan: `BRD_BacaTepat_v2.md`, terutama Bab 9, 11, 12, 18, 19, 20, dan 21.

Audit ini menilai implementasi dalam workspace saat pemeriksaan. Tidak ada perbaikan kode aplikasi, penambahan integrasi, perubahan navigasi, perubahan database, migrasi, atau perubahan SQL. Pengujian tambahan hanya memakai fixture sintetis dan file test sementara, yang dihapus setelah pemeriksaan. Laporan ini adalah hasil akhir pekerjaan, bukan persetujuan untuk implementasi berikutnya.

## A. Ringkasan

**BacaTepat masih membutuhkan perbaikan alur utama sebelum pengujian pengguna yang bertujuan menilai sistem pembelajaran secara utuh.** Prototipe demo dapat dipakai untuk sesi evaluasi antarmuka terbatas dengan pendamping, setelah peserta diberi tahu fitur mana yang simulasi. Aplikasi belum layak diperlakukan sebagai sistem operasional untuk mencatat hasil belajar siswa.

Alur pilihan ganda pada **demo lokal** sudah memiliki hubungan nyata di memori: identitas siswa → diagnostik → penguasaan awal → rekomendasi → latihan → riwayat → penguasaan → tampilan siswa/guru. Pengujian juga membuktikan pemisahan riwayat antarsiswa, penolakan penyelesaian yang tidak lengkap, snapshot soal, dan pencegahan duplikasi token penyelesaian latihan. Keberhasilan tersebut tidak berlaku otomatis untuk rekaman, evaluasi suara, atau mode API.

Implementasi aktual memiliki **dua mode**:

| Mode | Aktivasi dan sumber data | Batas nyata |
|---|---|---|
| Demo lokal | `flutter run` tanpa `API_BASE_URL`; singleton `TeacherDemoStore` dan `StudentDemoStore` | Data pembelajaran baru ada dalam memori proses. Logout/login dalam proses yang sama mempertahankan data; proses baru tidak menjamin data tersebut. Kredensial demo bukan autentikasi server. |
| API | Build dengan `--dart-define=API_BASE_URL=...`; login, restore, `auth/learning-data`, dan latihan pilihan ganda memakai HTTP | Sebagian besar mutasi administrasi, diagnostik Flutter, generator, rekaman, evaluasi, dan ekspor masih mengikuti alur lokal/simulasi. Endpoint Laravel sudah ada tetapi belum semuanya dipanggil dari UI. |

Nama `DemoStore` tidak berarti semua isinya selalu data dummy: `loadAccount()` juga memuat data server ke objek yang sama. Sebaliknya, keberadaan Laravel dan SQL tidak membuktikan setiap tombol menyimpan ke MySQL. `api/README.md` sendiri menyatakan batas integrasi ini; penelusuran pemanggilan aktual mengonfirmasinya.

Risiko terbesar:

1. **Diagnostik siswa mode API terputus.** Halaman memakai validasi lokal yang membutuhkan kunci, sementara API dengan benar tidak mengirim kunci kepada siswa. Soal khusus diagnostik juga tidak disertakan dalam katalog siswa tersebut. Siswa dapat melihat tes aktif tetapi tidak dapat mengerjakannya melalui UI (AUD-01).
2. **Makna hasil belajar salah.** Skor latihan 0 tetap berlabel “DIKUASAI”; materi lanjutan kosong diterjemahkan beranda sebagai semua aspek sudah dikuasai; jawaban diagnostik dapat diganti setelah feedback sampai menjadi benar (AUD-05, AUD-06).
3. **Perubahan guru belum menjadi perubahan server.** Data yang tampak berhasil disimpan dapat hilang setelah refresh/login; guru dan siswa di perangkat berbeda tidak menerima hasil tindakan yang sama (AUD-02).
4. **Siklus rekaman → evaluasi → penguasaan belum terhubung dari Flutter.** Pengiriman hanya menandai boolean; evaluasi lokal hanya mengubah objek rekaman (AUD-03, AUD-04).
5. **Ada kegagalan di luar data demo bawaan.** Laporan mengasumsikan ID siswa/kelas 1; perubahan tingkat materi selama sesi mengubah klasifikasi hasil; hasil API kehilangan rincian jawaban saat dimuat (AUD-07 sampai AUD-09).

### Metode, bukti, dan batas pemeriksaan

Penelusuran meliputi seluruh inventaris **19 route guru dan 10 route siswa**, welcome/login, shell navigasi, store/model, TTS, controller/service API terkait, serta hubungan pemanggilnya. README utama dan mobile masih sangat singkat; `api/README.md` dan BRD lebih menjelaskan perilaku yang diharapkan. Komentar lama seperti “no routes are wired yet” tidak dipakai sebagai bukti status fitur.

Desain yang diperiksa langsung: `design-pages/05-siswa-diagnostic.png`, `10-siswa-exercise-summary.png`, dan `32-guru-review.png`; ditambah lembar screenshot lama `mobile/review/screenshots/final/S-review.png` serta `G-review-03.png`. `mobile/review/final-visual-review.md` bertanggal 21 November 2026 adalah **bukti historis**, bukan hasil audit runtime saat ini. Beberapa isinya sudah berbeda dari kode sekarang, misalnya pertanyaan dan grafik. Tidak semua 38 gambar desain dibuka satu per satu pada audit ini, dan tidak ada klaim kesesuaian piksel seluruh halaman.

| Pemeriksaan | Hasil yang benar-benar diperoleh | Arti dan batas |
|---|---|---|
| `flutter test --no-pub --reporter expanded` | **69 test lulus** | Unit dan widget test yang sudah ada. Termasuk rendering route 320, 390, 1280 dp; alur pilihan ganda; identitas; adaptif; TTS dengan engine pengganti. Bukan uji perangkat atau HTTP live. |
| Test audit sementara | **12 skenario lulus sebagai reproduksi/karakterisasi** | Sebagian assertion sengaja membuktikan perilaku bermasalah. “Lulus” di sini berarti temuan berhasil direproduksi, bukan aplikasi memenuhi BRD. Rincian di bawah. |
| `flutter analyze --no-pub` | **No issues found**, exit 0 | Pemeriksaan statis Flutter, termasuk test sementara sebelum dihapus. Tidak menilai kebenaran alur pembelajaran. |
| Sintaks PHP | **47 file lolos `php -l`** | Memeriksa app, routes, config, bootstrap, database PHP, dan tests. Tidak membuktikan query/endpoint berjalan. |
| `flutter devices` | Windows, Chrome, Edge; **tidak ada Android terhubung** | Tidak menjalankan Android, emulator Android, mikrofon, atau suara TTS native. |
| Backend integration test | **Tidak dijalankan** | `api/vendor/autoload.php` tidak tersedia. Tidak ada database uji terisolasi yang disiapkan/diidentifikasi untuk audit; script API menambah data dan beberapa uji melakukan penghapusan. Tidak menginstal layanan atau menjalankan seed/migrasi pada database pengguna. |
| Kontrak data API | Ditelusuri statis dan diuji dengan payload sintetis sesuai controller | Membuktikan masalah pemetaan frontend; tidak mengklaim sesi HTTP/MySQL berhasil. |
| Kontras | Dihitung dari warna solid kode dengan luminansi sRGB | Sampel pasangan warna, bukan sertifikasi aksesibilitas seluruh aplikasi. |

Skenario audit tambahan yang dijalankan:

| Uji | Skenario dan observasi |
|---|---|
| T01 | Welcome → login kosong/salah ditolak → login Andi → diagnostik (huruf salah, aspek lain benar) → rekomendasi materi 5 → materi → latihan benar → beranda → progres → profil → logout → login Siti. Riwayat Siti kosong; riwayat Andi tetap ada. Materi lanjutan kosong memunculkan pesan semua aspek dikuasai meski huruf masih `sedang_berlatih`. |
| T02 | Latihan materi 5 dijawab salah: skor 0, label `DIKUASAI` tetap tampil. |
| T03 | Pada setiap soal diagnostik, ketuk jawaban salah, lalu benar setelah feedback: hasil akhir 100 dan semua aspek dikuasai. |
| T04 | Arsipkan objek materi setelah jawaban dipilih: hasil tidak tersimpan, halaman berubah menjadi materi tidak tersedia tanpa pesan penyelamatan jawaban. |
| T05 | Ubah level materi 1 → 3 setelah sesi dimulai: snapshot soal tetap level 1 tetapi attempt disimpan sebagai level 3. |
| T06 | `submitRecordingPreview()` mengubah flag siswa tanpa menambah item antrean guru. |
| T07 | Simpan evaluasi guru 90/80 pada rekaman demo: status rekaman berubah, mastery/rekomendasi tidak bertambah. |
| T08 | Buka laporan ketika siswa yang dapat diakses hanya ID 2, 3, 4: assertion dropdown “exactly one item” tertangkap. |
| T09 | Selesaikan diagnostik lalu buka halaman evaluasi: judul/riwayat tes tidak ada, muncul keadaan belum ada penilaian. |
| T10 | Soal dengan hint “Jawabannya b.” lolos `validationIssues()`. |
| T11 | Muat payload latihan server dengan skor 100, `question_count=1`, `correct_count=1`: model menjadi `correctCount=0`, `answeredQuestionCount=0`. Rendering hasil menurunkan kedua hitungan dari daftar kosong itu. Ini uji pemetaan, bukan klik HTTP live. |
| T12 | Muat katalog siswa tanpa `is_correct`, dengan tes empat aspek aktif: `diagnosticQuestionsFor()` kosong karena validasi kunci. |

Fixture awal test sementara sempat kekurangan argumen constructor; helper scroll juga disesuaikan untuk tombol di bawah viewport. Keduanya diperbaiki pada test sementara saja; hasil akhir di atas berasal dari eksekusi ulang yang selesai. Tidak diklasifikasikan sebagai bug aplikasi.

Istilah bukti pada laporan: **W** = interaksi widget saat audit; **U** = eksekusi unit/model; **S** = penelusuran kode; **V** = gambar yang diperiksa, dengan usia bukti dijelaskan. Tidak ada pengujian langsung dengan anak/guru, screen reader, keyboard virtual Android, proses HTTP live, queue AI, unggah audio, pemulihan backup, atau beban 50 pengguna.

## B. Peta alur Siswa

```mermaid
flowchart TD
  W[Welcome] --> L[S1 Login siswa / ganti peran]
  L --> H[S2 Beranda]
  H --> D[S3 Diagnostik]
  D --> DR[Ringkasan diagnostik dalam S3]
  DR --> H
  DR --> P[S4 Daftar latihan]
  H --> M[S5 Detail materi rekomendasi]
  P --> M
  M --> X[S6 Kerjakan latihan]
  X --> R[Ringkasan latihan dalam S6]
  R --> H
  R --> G[S9 Kemajuan]
  R --> X
  R --> A[S7 Rekaman simulasi]
  H --> E[S8 Hasil dari Guru]
  E --> G
  H --> F[S10 Profil]
  F --> W
  D -. hasil demo .-> S[Store per siswa]
  X -. hasil demo / API pilihan ganda .-> S
  S --> H
  S --> G
  S -. dibaca guru .-> T[Hasil / detail / grafik Guru]
  A -. hanya flag kirim .-> E
```

Empat tab tetap: **Beranda, Latihan, Kemajuan, Profil**. Tab juga tersedia saat pengerjaan; perpindahan memakai `pushReplacementNamed`. Halaman detail memakai panah `maybePop`. Hasil diagnostik dan latihan adalah state internal halaman, bukan route hasil terpisah. S8 diakses dari kartu diagnostik selesai dan tombol hasil aktivitas; S8 sebenarnya menampilkan evaluasi suara dan latihan terakhir, bukan rincian diagnostik.

| Tahap | Implementasi dan tindakan berikutnya | Penilaian |
|---|---|---|
| 1–3 Buka, pilih peran, login | Welcome otomatis menuju login siswa; pilihan guru ada pada login. Validasi kosong dan kredensial salah ada. | Alur demo teruji. Pilihan peran bukan halaman pilihan dua kartu; istilah “demo/pratinjau” masih muncul pada form mode API. |
| 4 Beranda | Menampilkan identitas, rekomendasi/tes, dua aktivitas latihan terakhir. | Identitas sesuai pada uji; keadaan tidak ada rekomendasi dapat memberi kesimpulan mastery salah. |
| 5–7 Diagnostik, hasil, rekomendasi | Empat aspek dari tes kelas aktif; satu jawaban per soal; hasil lokal memicu mastery dan rekomendasi. | Demo terhubung, tetapi feedback membocorkan benar/salah sebelum komit; mode API terputus. |
| 8–9 Materi dan mulai latihan | Rekomendasi menuju detail dengan ID materi; daftar juga membuka seluruh materi aktif. | Materi tanpa soal masih terdaftar; tidak ada kendali hierarki aspek pada daftar. |
| 10 Audio instruksi | `QuestionAudioButton` menyuarakan prompt melalui `flutter_tts`. | Kontrol play/stop/fallback teruji dengan engine pengganti. Kualitas suara Android belum diuji. Audio contoh materi belum tersedia. |
| 11–12 Jawab dan feedback | Latihan mengunci pilihan setelah dipilih; diagnostik masih dapat berganti pilihan. | Penilaian demo berbasis kunci; warna pilihan mode API tidak mengikuti hasil benar dari server. |
| 13–16 Selesai, hasil, histori, rekomendasi berikut | Demo menyimpan attempt lengkap dengan token; API mengirim jawaban/finish dan memuat ulang data. | Hasil/mastery/angka ringkasan tidak selalu konsisten. Perubahan materi dapat mengganggu sesi. |
| 17 Progres dan profil | Grafik dari mastery bertanggal; riwayat latihan terpisah dari diagnostik; profil baca saja dan pembesaran teks. | Sumber data membaik; label/sumber audio dan ukuran teks masih perlu perbaikan. |
| 18 Logout | Identitas dihapus dan stack kembali welcome; mode API memanggil logout server. | Demo teruji lintas akun. Logout saat server tidak terjangkau belum memiliki opsi keluar lokal. |

## C. Peta alur Guru

```mermaid
flowchart TD
  W[Welcome / login siswa] --> L[G1 Login Guru melalui ganti peran]
  L --> H[G2 Dashboard]
  H --> S[G3 Data siswa]
  S --> SF[G4 Tambah / ubah siswa]
  S --> SD[G14 Detail siswa]
  SD --> O[Ganti rekomendasi + alasan]
  H --> C[G5 Kelas]
  C --> CF[G18 Form kelas]
  H --> M[G6 Bank materi]
  M --> MF[G7 Form materi]
  M --> MG[G8 Generator materi simulasi]
  H --> MORE[Menu Lainnya]
  MORE --> Q[G9 Bank soal + dialog editor]
  Q --> QG[G10 Generator soal simulasi]
  MORE --> D[G11 Tes diagnostik]
  D --> DB[G19 Builder]
  D --> DR[G12 Hasil diagnostik]
  DR --> SD
  MORE --> A[G13 Evaluasi rekaman simulasi]
  MORE --> P[G15 Grafik]
  MORE --> R[G16 Laporan / pratinjau]
  MORE --> F[G17 Profil]
  F --> W
```

Menu utama guru mengutamakan Ringkasan, Siswa, Kelas, Materi, dan Lainnya. Soal, Diagnostik, Evaluasi, Perkembangan, Laporan, dan Profil berada pada menu Lainnya. G18/G19 adalah tambahan implementasi; nomor tidak boleh disamakan dengan nomor file desain, misalnya gambar desain 38 adalah menu Lainnya.

| Tahap | Koneksi aktual | Batas/masalah |
|---|---|---|
| 1–4 Buka, peran, login, dashboard | Login demo guru dan API dipisahkan oleh konfigurasi; dashboard membaca store sesuai guru. | Mode API belum diuji live; statistik diagnostik diturunkan dari keberadaan mastery, bukan selalu hasil diagnostik selesai. |
| 5–7 Kelas/siswa, tambah/edit, pindah kelas | Daftar scoped; form memutasi store, validator nama/username/password; kelas berisi siswa tidak dihapus. | Tidak menyimpan melalui endpoint; keadaan belum ada kelas kurang memberi jalan keluar; tahun ajaran tetap. |
| 8–10 Materi, soal, generator | Materi terkait ID soal; soal harus disetujui; generator menghasilkan draf lokal. | Draf generator soal belum lengkap; materi baru tidak otomatis mempunyai soal; generator bukan panggilan AI nyata. |
| 11–12 Tes dan hasil diagnostik | Builder → draf → aktif → hasil → detail siswa. | Tidak ada edit draf/atur ulang urutan/tutup tes pada UI; soal lisan disaring; hasil siswa API tidak melalui alur ini. |
| 13 Detail perkembangan | Menampilkan mastery, hasil diagnostik, rekomendasi, flag pendampingan, rekaman. | Tidak menyediakan daftar rincian percobaan latihan beserta jawaban untuk ditelusuri guru. |
| 14 Evaluasi suara | Ada antrean, pemutar simulasi, formulir 0–100, komentar/saran. | Tidak ada suara nyata diputar; simpan tidak memperbarui mastery/rekomendasi atau server. |
| 15 Grafik | Filter siswa/aspek, seri dari mastery. | “Rata-rata kelas” mencampur kelas dan membobot aktivitas; tidak ada filter kelas/periode. |
| 16 Laporan | Pilih siswa/kelas/periode → dialog pratinjau. | ID bawaan bermasalah, periode tidak konsisten, ekspor hanya simulasi. |
| 17–18 Profil/logout | Profil lokal dapat disunting; logout mode API tersedia. | Ganti password masih simulasi; simpan profil/retensi tidak ke server. |

## D. Matriks hasil audit

Definisi: **LULUS** = sesuai pada cakupan uji yang dinyatakan; **PERLU PERBAIKAN** = berjalan tetapi membingungkan/tidak konsisten; **GAGAL** = alur tidak berjalan atau hasil salah; **BELUM TERSEDIA** = tidak ada implementasi yang dapat dipakai dari UI; **SIMULASI** = demonstrasi lokal; **BELUM DAPAT DIUJI** = kondisi/perangkat/layanan belum diuji. Status bukan persentase kesiapan produk.

| Fitur / kebutuhan BRD | Demo Flutter | Mode API dari Flutter / layanan nyata | Bukti dan catatan |
|---|---|---|---|
| Welcome, peran, login kosong/salah; FR-AUTH-01 | LULUS dalam demo | BELUM DAPAT DIUJI live | W T01 + suite login; kode API validasi/token tersedia. |
| Identitas siswa/profil; FR-SISWA-02 | LULUS | BELUM DAPAT DIUJI live | W/U pemisahan akun; mapping user/student diperiksa. |
| Akun siswa nonaktif | LULUS pada model | BELUM DAPAT DIUJI live | `authenticateStudent`, API status dan cabut token. |
| Diagnostik pilihan ganda; FR-DIAG-03..07 | PERLU PERBAIKAN | GAGAL pada kontrak frontend | U/W T03, T12; AUD-01, AUD-05. |
| Soal baca lisan diagnostik; FR-DIAG-06 | BELUM TERSEDIA | BELUM TERSEDIA dari UI | Backend memiliki jalurnya, belum diuji live. |
| Hasil diagnostik tersimpan sekali; BRL-15 | LULUS dalam memori | GAGAL untuk tes baru dari UI | Suite menolak pengulangan; T12. |
| Buka lagi hasil diagnostik siswa; FR-DIAG-08 | GAGAL pada tujuan kartu | PERLU PERBAIKAN | T09; skor terbaru bisa dilihat di progres, bukan riwayat tes. |
| Rekomendasi awal rule-based; FR-PRACTICE-01 | LULUS pada model | BELUM DAPAT DIUJI live | Suite aspek/threshold; layanan PHP dibaca. |
| Keadaan materi lanjutan kosong | GAGAL pada pesan beranda | PERLU PERBAIKAN pada kode | T01; AUD-06, AUD-11. |
| Materi → soal yang terkait | LULUS untuk filter demo | PERLU PERBAIKAN | Suite menolak soal tidak sesuai; katalog API detail memakai syarat berbeda. |
| Latihan PG, scoring, histori; FR-PRACTICE-03 | LULUS pada hasil tersimpan | PERLU PERBAIKAN | 69 test + T01; jalur HTTP ada; ringkasan API AUD-09. |
| Feedback hasil/mastery | GAGAL | GAGAL pada pemetaan/tampilan | T02; AUD-06, AUD-09. |
| Ulangi/submit ganda | LULUS pada model demo | BELUM DAPAT DIUJI live | Completion token, payload berbeda ditolak; server finish berpenjaga status. |
| Keluar sebelum selesai / lanjut lagi | PERLU PERBAIKAN | PERLU PERBAIKAN pada kode | Tidak dihitung selesai; tidak ada konfirmasi/resume UI yang lengkap. |
| Snapshot soal/opsi | LULUS untuk edit soal yang diuji | BELUM DAPAT DIUJI live | Suite + `AttemptQuestions`; snapshot metadata materi masih AUD-07. |
| Promosi, penurunan, pendampingan | LULUS untuk kasus unit demo | PERLU PERBAIKAN pada kode PHP | Implementasi algoritma berbeda; AUD-12. |
| Teacher override | LULUS pada store demo | SIMULASI pada UI guru | Scope/alasan/hold teruji; UI tidak memanggil endpoint override. |
| TTS prompt play/stop/fallback | LULUS dengan engine test | BELUM DAPAT DIUJI suara native | Android tidak dijalankan. |
| Audio contoh bacaan materi | BELUM TERSEDIA | BELUM TERSEDIA dari UI | S5 mengajak mendengar tanpa kontrol audio contoh. |
| Rekam/putar/kirim; FR-AUDIO-01..02 | SIMULASI | SIMULASI pada UI | T06; backend upload tidak dipanggil. |
| Antrean/evaluasi suara; FR-EVAL-01..04 | SIMULASI; GAGAL pada update mastery | SIMULASI pada UI | T07; AUD-03, AUD-04. |
| Tambah/edit siswa/kelas; FR-STUDENT, FR-CLASS | SIMULASI dengan mutasi lokal | SIMULASI pada UI | Validasi dasar ada; server tidak menerima tindakan form. |
| Scope detail siswa/hasil/override guru | LULUS pada kasus demo yang diuji | BELUM DAPAT DIUJI API live | Guard query/route ditelusuri; kebijakan riwayat pindah kelas belum konsisten. |
| Materi/soal/review draf; FR-MATERIAL | SIMULASI dengan validasi lokal | SIMULASI pada UI | Snapshot soal ada; AUD-11, AUD-19. |
| Generator materi/soal; FR-AI-01..02 | SIMULASI | SIMULASI pada UI | Endpoint/job tersedia, tidak dipanggil generator Flutter. |
| Tes guru buat/aktif | SIMULASI dengan validasi | SIMULASI pada UI | Empat aspek dicek ketika aktivasi, bukan lengkap saat simpan draf. |
| Edit/tutup tes, urutan soal | BELUM TERSEDIA pada UI | BELUM TERSEDIA pada UI | AUD-18. |
| Progres siswa | PERLU PERBAIKAN | PERLU PERBAIKAN pada mapping | Grafik memakai waktu aktual; sumber audio/histori AUD-17. |
| Progres guru | PERLU PERBAIKAN | PERLU PERBAIKAN pada kode | AUD-16. |
| Laporan/ekspor PDF | SIMULASI; GAGAL untuk ID tertentu | SIMULASI pada UI | Backend PDF ada tetapi belum diuji dan isinya belum lengkap. |
| Profil guru, password/reset | SIMULASI | SIMULASI pada UI | AUD-02, AUD-23. |
| Logout dan login akun lain | LULUS dalam demo | BELUM DAPAT DIUJI live | T01; kode network failure/freshness AUD-25. |
| Retensi audio/AI queue/privasi upload | BELUM DAPAT DIUJI | BELUM DAPAT DIUJI | Pemeriksaan kode saja; tidak menjalankan layanan/database. |

### Kondisi khusus

| Kondisi | Hasil audit |
|---|---|
| Login kosong / salah | Dicegah pada uji widget; pesan berbahasa Indonesia. Tidak ada uji throttle melalui HTTP. |
| Belum diagnostik / belum latihan | Riwayat awal kosong, tidak diberi skor latihan fiktif. Daftar masih mengizinkan latihan bebas sebelum baseline. |
| Belum rekomendasi / materi tidak tersedia | Empty state ada, tetapi beranda menyamakan baseline lengkap dengan semua aspek dikuasai. |
| Materi tanpa soal yang sesuai | Demo tidak membuat skor; detail menunjukkan latihan belum tersedia. Daftar tetap mengajak membuka materi tersebut. |
| Latihan tidak selesai | Tidak dimasukkan ke riwayat selesai demo. Progres jawaban lokal hilang setelah keluar halaman. |
| Submit berulang / pengulangan sengaja | Token sama tidak menggandakan hasil demo; latihan baru memakai token baru dan nomor percobaan bertambah. HTTP retry belum diuji. |
| Guru tanpa siswa | Keadaan kosong tersedia di daftar/dashboard. Laporan dengan daftar kosong tidak membuktikan aman saat daftar nonkosong tanpa ID 1; T08 membuktikan kegagalan kasus kedua. |
| Guru tanpa kelas | Form siswa masih bisa diisi tanpa tujuan kelas yang valid; save store berhenti diam-diam (AUD-22). |
| Guru di luar cakupan akses | Guard detail/hasil/override dan query scope ditemukan; suite mencakup model scope. Belum uji seluruh endpoint live dengan dua guru. |
| Pindah kelas | Profil berpindah, histori menyimpan kelas lama. Beberapa query memakai kelas historis, lainnya profil terkini; AUD-24. |
| Ubah/arsip materi yang pernah dikerjakan | Histori selesai menyimpan judul/aspek/soal; sesi berjalan tidak sepenuhnya terlindungi (T04/T05). |
| Rekaman belum ada / belum dinilai | Empty/pending state ada. Data antrean demo Andi/Siti sudah di-seed sebelum siswa merekam; tidak boleh dihitung sebagai aktivitas baru. |
| Data panjang/tidak lengkap | Validator dasar ditelusuri; layout pilihan berupa baris tetap dan tile tinggi 80. Tidak ada uji konten panjang/200% teks yang lengkap; jangan menganggap render data bawaan mencakupnya. |
| Logout/login kembali | Riwayat demo milik akun sebelumnya tidak tampil pada akun kedua dalam T01. Persistensi lintas proses/server tidak dibuktikan. |

## E. Daftar temuan

Prioritas **Critical** berarti jalur inti terhenti dalam mode yang dimaksud; **High** berarti penilaian/data/alur utama salah atau terputus; **Medium** berarti fungsi terbatas atau membingungkan dan memerlukan penanganan sebelum uji mandiri. Lokasi mengacu baris kode pada saat audit. Rekomendasi di bawah belum diimplementasikan.

### AUD-01: Diagnostik mode API tidak dapat memakai data yang diterimanya

- **Fitur/alur:** S2 → S3 → hasil → rekomendasi awal, mode API.
- **Masalah:** `LearningDataController` hanya memberi katalog soal approved yang terkait materi aktif dengan penggunaan practice/both kepada siswa; opsi tidak berisi `is_correct`. `loadAccount()` menghasilkan kunci null. S3 tetap memanggil `diagnosticQuestionsFor()` yang membutuhkan seluruh ID tes dan kunci valid. S3 juga tidak memanggil endpoint mulai/jawaban/selesai diagnostik.
- **Reproduksi:** gunakan payload siswa dengan tes empat aspek aktif dan opsi tanpa kunci; buka S3 atau panggil selektor tes. T12 mengembalikan daftar kosong dengan kesalahan kunci. Soal diagnostic-only akan gagal lebih awal karena tidak ada pada katalog.
- **Dampak:** siswa baru mode API tidak dapat membentuk baseline dari UI; pesan “belum ada tes” menyamarkan kegagalan kontrak.
- **Prioritas/status/bukti:** **Critical · GAGAL · U/S**. Backend live belum dijalankan.
- **BRD:** FR-DIAG-03..08, BR-001/002, Bab 19 tahap 3–9.
- **Rekomendasi:** gunakan endpoint diagnostik dan snapshot attempt dari server; penilaian tetap di server. Jangan menyelesaikan masalah dengan mengirim kunci kepada siswa. Bedakan tes kosong, data rusak, dan gagal memuat.
- **Lokasi:** `api/app/Http/Controllers/LearningDataController.php:29`; `mobile/lib/features/teacher/teacher_demo_store.dart:612,1032,1046`; `mobile/lib/features/student/diagnostic/student_diagnostic_page.dart:27,269`.

### AUD-02: Mutasi guru hanya mengubah memori, termasuk saat login ke API

- **Fitur/alur:** tambah/edit/nonaktifkan siswa, consent, kelas, materi/soal, aktivasi tes, profil/retensi, override dan pendampingan.
- **Masalah:** handler memanggil `TeacherDemoStore`/`StudentDemoStore`; tidak ada cabang request API untuk penyimpanan tindakan tersebut. `LearningSession.refresh()` memuat ulang dan mengganti isi store. Penambahan lokal setelah hydrate juga memakai penghitung ID demo tetap (5/105/4/6/10/3), berisiko bertabrakan dengan ID server.
- **Reproduksi:** pada mode API, ubah profil atau rekomendasi melalui UI, kemudian refresh data/login ulang. Dari kode, perubahan lokal akan diganti nilai server. Ini skenario penelusuran, belum dijalankan terhadap server.
- **Dampak:** guru percaya tindakannya berlaku, siswa perangkat lain tidak menerimanya; perubahan akun/consent/retensi tidak otoritatif.
- **Prioritas/status/bukti:** **High · SIMULASI pada UI API · S**.
- **BRD:** FR-STUDENT, FR-CLASS, FR-MATERIAL, FR-DIAG-01..02, FR-PRACTICE-06, FR-GURU-02; NFR-14.
- **Rekomendasi:** pisahkan adapter demo dan server; setiap form mode API harus menyimpan ke endpoint yang sesuai, menunggu hasil, lalu merekonsiliasi ID/data. Tandai fitur yang belum tersambung sebelum pengguna mengirim form.
- **Lokasi:** `mobile/lib/core/api/learning_session.dart:54`; `mobile/lib/features/teacher/teacher_demo_store.dart:559,685,777,833,864,930,1005,1145`; `mobile/lib/features/teacher/students/students_pages.dart:616,811`; `mobile/lib/features/student/student_demo_store.dart:1041`.

### AUD-03: Kirim rekaman tidak menghasilkan rekaman atau antrean guru

- **Fitur/alur:** hasil latihan → S7 → kirim → G13 → S8.
- **Masalah:** S7 hanya menjalankan timer dan flag; putar hanya mengubah state selama dua detik. `_send()` tidak membuat file, attempt answer, atau `DemoRecording`. Route menerima judul materi sebagai target, bukan ID soal/attempt dan teks target snapshot. G13 membaca dua rekaman seed yang tidak berasal dari tombol kirim siswa.
- **Reproduksi:** rekam simulasi beberapa detik dan kirim; jumlah antrean guru tidak berubah. T06 menguji perubahan flag vs jumlah rekaman.
- **Dampak:** siswa menunggu penilaian untuk kiriman yang tidak dapat ditemukan guru. Ini tidak dapat dipakai menilai kemampuan membaca lisan.
- **Prioritas/status/bukti:** **High · SIMULASI · U/S**. Label “tidak ada audio tersimpan” sudah ada dan merupakan keterbukaan yang baik, tetapi tidak menutup kebutuhan BRD.
- **BRD:** FR-AUDIO-01..04, BRL-07/13, Bab 11.3.
- **Rekomendasi:** sambungkan target soal, perekaman, playback lokal, consent, upload, dan antrean; sampai itu tersedia, jangan menampilkan simulasi sebagai aktivitas yang menunggu tindakan guru nyata.
- **Lokasi:** `mobile/lib/features/student/audio/student_audio_page.dart:39,290,315,338,422`; `mobile/lib/features/student/student_demo_store.dart:1152`; `mobile/lib/features/student/practice/student_practice_pages.dart:1102`; `mobile/lib/features/teacher/teacher_demo_store.dart:537`.

### AUD-04: Evaluasi guru tidak memperbarui penguasaan/rekomendasi

- **Fitur/alur:** G13 simpan penilaian → S8 → S9/rekomendasi/dashboard.
- **Masalah:** `saveEvaluation()` hanya mengubah nilai, komentar, dan status rekaman. Tidak menghubungkan ke soal/attempt, tidak menambah mastery, dan tidak memproses rekomendasi. Perubahan dapat terlihat di S8 dalam proses yang sama, tetapi progres tidak mengikuti. Model juga tidak merekam revisi evaluasi.
- **Reproduksi:** beri nilai 90/80 pada rekaman demo; T07 membuktikan rekaman dievaluasi sementara mastery/rekomendasi tetap kosong.
- **Dampak:** nilai suara tidak memengaruhi keputusan belajar; hasil siswa dan grafik dapat bertentangan.
- **Prioritas/status/bukti:** **High · GAGAL pada integrasi lokal / SIMULASI penyimpanan · U/S**.
- **BRD:** FR-EVAL-02/04, BRL-10/18.
- **Rekomendasi:** satu proses penilaian resmi harus memperbarui jawaban lisan, finalisasi attempt, mastery append-only, dan rekomendasi; gunakan layanan server yang sudah ada melalui UI setelah diuji.
- **Lokasi:** `mobile/lib/features/teacher/audio_review/audio_review_page.dart:400`; `mobile/lib/features/teacher/teacher_demo_store.dart:1119`; pembanding backend `api/app/Http/Controllers/RecordingController.php:162,204`.

### AUD-05: Diagnostik dapat diselesaikan dengan mencoba jawaban sampai benar

- **Fitur/alur:** S3 → penguasaan awal → rekomendasi.
- **Masalah:** pilihan langsung berubah warna menurut kunci dan menampilkan hint/feedback; `onTap` tetap aktif. Jawaban terakhir yang benar dipakai sebagai hasil tanpa menyimpan kesalahan sebelumnya. Tombol “Sebelumnya” juga memungkinkan revisi.
- **Reproduksi:** ketuk opsi salah lalu opsi benar pada setiap soal sebelum lanjut. T03 menghasilkan skor 100 dan empat status dikuasai, meskipun seluruh respons pertama salah.
- **Dampak:** baseline mengukur kemampuan menemukan feedback, bukan jawaban diagnostik mandiri; siswa dapat melewati aspek yang masih sulit.
- **Prioritas/status/bukti:** **High · GAGAL untuk validitas alur diagnostik · W/U**.
- **BRD:** BR-001, FR-DIAG-04..07; tujuan Bab 11.1; larangan membocorkan jawaban dalam lingkup audit.
- **Rekomendasi:** tetapkan kapan respons diagnostik dikomit; berikan feedback pedagogis setelah penyelesaian atau pisahkan percobaan belajar dari hasil diagnostik. Jangan membuka kunci lewat perubahan warna sebelum komit.
- **Lokasi:** `mobile/lib/features/student/diagnostic/student_diagnostic_page.dart:168,187,233`; `mobile/lib/features/student/student_widgets.dart:208`; `mobile/lib/features/student/student_demo_store.dart:539`.

### AUD-06: Label penguasaan tidak mengikuti data

- **Fitur/alur:** ringkasan S6 dan beranda S2 setelah adaptasi.
- **Masalah:** label `DIKUASAI` dan pesan “Dua latihan bagus lagi…” statis. Ketika rekomendasi/material aktif tidak ada, S2 memakai `hasCompleteDiagnosticBaseline` untuk mengatakan semua aspek dikuasai; itu hanya berarti diagnostik empat aspek selesai, bukan semua mastered.
- **Reproduksi:** T02 memberi skor 0 tetapi tetap `DIKUASAI`. T01 menyelesaikan satu latihan huruf dengan benar, tidak ada alternatif materi huruf, dan beranda mengatakan semua aspek dikuasai walau mastery huruf `sedang_berlatih`.
- **Dampak:** anak dan guru menerima kesimpulan kemampuan yang salah; kekurangan konten tersembunyi sebagai keberhasilan.
- **Prioritas/status/bukti:** **High · GAGAL · W/U**.
- **BRD:** FR-PRACTICE-01/04, FR-SISWA-01, Bab 11.2.
- **Rekomendasi:** tampilkan status mastery dari keputusan adaptif; bedakan selesai latihan, skor baik, mastered, belum diagnostik, dan menunggu materi. Pesan kenaikan tingkat harus mengikuti streak aktual.
- **Lokasi:** `mobile/lib/features/student/dashboard/student_dashboard_page.dart:23,52`; `mobile/lib/features/student/practice/student_practice_pages.dart:1014,1038`; `mobile/lib/features/student/student_demo_store.dart:446`.

### AUD-07: Snapshot materi belum melindungi sesi berjalan

- **Fitur/alur:** S6 sedang dikerjakan ketika materi disunting/diarsipkan.
- **Masalah:** soal disalin, tetapi `_material` masih referensi mutable. Penyimpanan menggunakan level materi terkini. Pemeriksaan status/aspek saat submit dapat menggagalkan sesi yang awalnya valid.
- **Reproduksi:** T05 mengubah level materi 1 → 3 setelah jawaban dipilih; attempt berlevel 3 dengan soal snapshot level 1. T04 mengarsipkan materi saat sesi berjalan; riwayat tidak bertambah dan layar berubah menjadi tidak tersedia.
- **Dampak:** adaptasi dapat menganggap siswa mengerjakan tingkat lebih tinggi; jawaban terbuang tanpa pemulihan. Riwayat yang sudah selesai tetap memiliki snapshot soal, sehingga masalah ini khususnya sesi yang belum selesai.
- **Prioritas/status/bukti:** **High · GAGAL · W/U**. Mutasi fixture merepresentasikan perubahan data saat sesi terbuka, bukan bukti sinkronisasi antarperangkat sudah tersedia.
- **BRD:** FR-PRACTICE-03..04, NFR-14; konsistensi snapshot yang diminta audit.
- **Rekomendasi:** snapshot identitas/versi materi, judul, aspek, tingkat, soal, dan rekomendasi saat mulai; tentukan kebijakan arsip terhadap attempt berjalan dan pesan pemulihannya.
- **Lokasi:** `mobile/lib/features/student/practice/student_practice_pages.dart:519,601,874`; `mobile/lib/features/student/student_demo_store.dart:594,612,669`; `mobile/lib/features/teacher/teacher_demo_store.dart:864,895`.

### AUD-08: Laporan mengasumsikan ID siswa dan kelas adalah 1

- **Fitur/alur:** Guru → Laporan dengan akun/data selain seed awal.
- **Masalah:** `_studentId` dan `_classId` diinisialisasi ke 1, tetapi item dropdown berasal dari data yang dapat diakses. Nilai awal tidak direkonsiliasi dengan pilihan yang tersedia.
- **Reproduksi:** sisakan siswa aktif 2/3/4 lalu buka G16. T08 menangkap assertion dropdown karena nilai 1 tidak memiliki item. Kasus serupa muncul setelah siswa 1 dinonaktifkan sementara siswa lain tetap aktif.
- **Dampak:** laporan tidak dapat dipakai pada data umum; lolos pada seed awal tidak mewakili akun guru lain. Assertion teruji pada widget debug; tampilan release belum diuji.
- **Prioritas/status/bukti:** **High · GAGAL · W**.
- **BRD:** FR-REPORT-01..02, Bab 18.2.
- **Rekomendasi:** pilih null/ID pertama yang sah dari scope aktif, rekonsiliasi saat data berubah, dan gunakan keadaan kosong yang eksplisit.
- **Lokasi:** `mobile/lib/features/teacher/reports/reports_page.dart:18,78,92`.

### AUD-09: Ringkasan dan feedback latihan API kehilangan makna jawaban

- **Fitur/alur:** jawab latihan mode API → ringkasan → riwayat.
- **Masalah:** `loadAccount()` memuat skor tetapi mengisi `answers` dan `questionSnapshots` kosong serta mengabaikan `correct_count`. `_result()` membaca daftar kosong itu sehingga menampilkan 0 dari 0 benar. Saat menjawab, teks feedback memakai `benar` dari server, tetapi warna tile memakai `correctAnswerIndex` yang null pada soal remote. `_correct` juga hanya bertambah pada cabang demo.
- **Reproduksi:** T11 memuat hasil server satu jawaban benar dan skor 100; hitungan model menjadi 0/0. Penelusuran handler menunjukkan jawaban benar API tetap mendapat warna salah dan bintang berjalan tidak bertambah. Bagian visual API belum diuji dengan server.
- **Dampak:** skor, warna, jumlah benar, dan penghargaan saling bertentangan; rincian pengerjaan tidak dapat ditelusuri dari model hasil.
- **Prioritas/status/bukti:** **High · GAGAL pada pemetaan / PERLU PERBAIKAN tampilan · U/S**.
- **BRD:** FR-PRACTICE-03/07, BRL-06, FR-SISWA-01.
- **Rekomendasi:** model hasil harus memuat hitungan otoritatif atau rincian snapshot; state pilihan harus memakai hasil penilaian server tanpa memerlukan kunci lokal.
- **Lokasi:** `mobile/lib/features/student/student_demo_store.dart:1166,1182`; `mobile/lib/features/student/practice/student_practice_pages.dart:535,559,772,875,904`.

### AUD-10: Tautan hasil diagnostik menuju halaman yang tidak memuat hasilnya

- **Fitur/alur:** diagnostik selesai → keluar → kartu tes selesai / buka tes lagi.
- **Masalah:** beranda mengarahkan tes selesai ke `/siswa/evaluasi`; pesan S3 menyatakan hasil ada di evaluasi. S8 hanya berisi evaluasi suara dan latihan terakhir. S9 menyajikan skor diagnostik terbaru, tetapi tidak ada daftar hasil tes dengan detail percobaan.
- **Reproduksi:** T09 menyelesaikan diagnostik lalu membuka S8: hasil tes tidak tampil, malah keadaan belum ada penilaian.
- **Dampak:** siswa merasa hasil hilang atau harus menunggu guru, meskipun tes pilihan ganda sudah selesai.
- **Prioritas/status/bukti:** **Medium · GAGAL pada tujuan navigasi · W/S**.
- **BRD:** FR-DIAG-08, S3/S8/S9 pada Bab 18.
- **Rekomendasi:** tujuan kartu hasil harus menunjukkan tes yang selesai; bedakan hasil tes otomatis dan evaluasi bacaan oleh guru.
- **Lokasi:** `mobile/lib/features/student/dashboard/student_dashboard_page.dart:70`; `mobile/lib/features/student/diagnostic/student_diagnostic_page.dart:67`; `mobile/lib/features/student/audio/student_audio_page.dart:371`; `mobile/lib/features/student/progress/student_progress_page.dart:37`.

### AUD-11: Katalog dan rekomendasi tidak konsisten dengan kesiapan soal

- **Fitur/alur:** buat materi/soal → rekomendasi → detail → mulai.
- **Masalah:** daftar siswa menampilkan semua materi aktif, termasuk materi 2 tanpa soal dan materi 4 level 2 yang soalnya level 1. Demo filter practice benar-benar menolak soal itu. Namun validator soal hanya mengecek aspek/status materi, tidak kesamaan level; guru dapat menyetujui soal yang tak akan dipakai. Selektor rekomendasi PHP hanya mencari materi aktif tanpa memastikan soal siap. Gap demo baru dievaluasi saat memproses hasil, bukan otomatis saat guru menyediakan konten.
- **Reproduksi:** buka materi 2/4 pada seed demo; tidak dapat mulai. Setujui soal level berbeda dengan materi; approval bisa lolos tetapi selektor latihan kosong. Pada layanan PHP, materi aktif kosong dapat terpilih lalu endpoint mulai menolak karena tidak ada soal.
- **Dampak:** siswa mendapat jalan buntu; guru tidak tahu pasangan materi/soal yang harus dilengkapi; rekomendasi dapat tetap kosong/usang setelah konten diperbaiki.
- **Prioritas/status/bukti:** **High · PERLU PERBAIKAN/GAGAL sesuai cabang · U suite/S**.
- **BRD:** FR-MATERIAL-01..03, FR-PRACTICE-01..03.
- **Rekomendasi:** satukan definisi “siap dilatih”, tampilkan kesiapan di bank materi, dan revalidasi rekomendasi/gap ketika ketersediaan konten berubah. Pertahankan penolakan soal tidak relevan; jangan memasang soal generik sebagai fallback.
- **Lokasi:** `mobile/lib/features/teacher/teacher_demo_store.dart:132,390,752`; `mobile/lib/features/student/practice/student_practice_pages.dart:31,365`; `mobile/lib/features/student/student_demo_store.dart:893,1019`; `api/app/Services/DiagnosticPlacement.php:48`; `api/app/Services/PracticeProgress.php:59`.

### AUD-12: Aturan adaptif PHP dan Dart memberikan keputusan berbeda

- **Fitur/alur:** selesai latihan → tingkat berikutnya / ulang / pendampingan.
- **Masalah:** PHP memprioritaskan materi sama saat skor <60 tanpa menghitung batas tiga pengulangan; pemilihan variasi tidak memprioritaskan materi belum dicoba secara lengkap. Setelah mastery level 3, PHP hanya melihat aspek setelah aspek sekarang dan selalu mulai level 1, sedangkan Dart mencari aspek belum mastered menurut urutan dan memakai level mastery yang tersimpan. Dart memutus streak ketika attempt aspek/level berbeda menyela; PHP memfilter aspek/level dahulu sehingga sela tidak memutusnya. Tidak ada satu definisi operasional bersama untuk kasus sela.
- **Reproduksi:** telusuri empat hasil rendah level 1 pada materi yang sama; PHP masih mengurutkan materi sama pertama. Bandingkan kenaikan setelah dua hasil tinggi yang disela latihan aspek lain. Bandingkan mastery setelah teacher override ke aspek lebih lanjut ketika aspek dasar belum mastered.
- **Dampak:** hasil demo tidak memprediksi perilaku server; pengulangan dapat berlangsung melampaui batas dan hierarki pembelajaran dapat terlewati.
- **Prioritas/status/bukti:** **High · GAGAL untuk batas pengulangan PHP / PERLU PERBAIKAN konsistensi · S**. Belum dieksekusi terhadap database.
- **BRD:** Bab 11.2 (`MAKS_ULANG=3`, hierarki, variasi, streak), BRL-05.
- **Rekomendasi:** sepakati tabel keputusan termasuk latihan bersela/override, lalu gunakan rangkaian fixture yang sama untuk kedua implementasi. Pastikan server menjadi sumber keputusan resmi.
- **Lokasi:** `api/app/Services/PracticeProgress.php:16,29,32,59`; `mobile/lib/features/student/adaptive_learning_service.dart:102,173,188,203,255`.

### AUD-13: Daftar latihan bebas tidak mencerminkan jalur adaptif

- **Fitur/alur:** S4 sebelum diagnostik atau saat aspek dasar belum mastered.
- **Masalah:** tab Semua menampilkan semua aspek/tingkat aktif. Peringatan diagnostik tidak mengubah kemampuan memulai latihan. Practice demo sebelum baseline tersimpan tetapi `_processPractice()` tidak membuat mastery; server `start()` tidak memeriksa baseline, sementara `PracticeProgress` tetap memproses hasil. Ini dua perilaku progres berbeda untuk tindakan pengguna yang sama.
- **Reproduksi:** akun tanpa diagnostik membuka S4 dan menyelesaikan materi 5. Demo memiliki skor latihan tetapi belum mastery/rekomendasi. Untuk API, verifikasi prasyarat `start()` dan pemanggilan `apply()` saat finish.
- **Dampak:** anak tidak tahu latihan mana bagian jalur rekomendasi; latihan yang selesai dapat terasa tidak meningkatkan progres. Aspek lebih lanjut bisa diakses sebelum dasar dikuasai.
- **Prioritas/status/bukti:** **Medium · PERLU PERBAIKAN · U suite/S**.
- **BRD:** FR-PRACTICE-02, Bab 11.2. BRD meminta rekomendasi dan alternatif pada aspek yang sama; audit tidak mengasumsikan semua eksplorasi harus dilarang.
- **Rekomendasi:** jelaskan dan sepakati fungsi latihan bebas serta dampaknya pada mastery; utamakan rekomendasi dan alternatif aspek yang sama; samakan prasyarat kedua mode.
- **Lokasi:** `mobile/lib/features/student/practice/student_practice_pages.dart:25,122`; `mobile/lib/features/student/student_demo_store.dart:774`; `api/app/Http/Controllers/PracticeController.php:33,98`.

### AUD-14: Keluar dari pengerjaan tidak memberi konfirmasi atau resume utuh

- **Fitur/alur:** S3/S6 → panah kembali/tab utama → kembali mengerjakan.
- **Masalah:** tab utama mengganti route saat pengerjaan; tidak ada `PopScope` atau penyimpanan jawaban parsial lokal. Backend practice bisa mengembalikan attempt `in_progress` beserta `jawaban/terkirim`, tetapi `_startRemote()` mengabaikannya dan indeks mulai lagi dari 0. UI juga mengubah semua tipe soal remote menjadi pilihan ganda.
- **Reproduksi:** jawab sebagian lalu ketuk tab Kemajuan/Profil dan buka latihan lagi. Demo mulai ulang tanpa hasil selesai (bagian terakhir ini benar). Pada mode API, baca payload resume dan mapping; jawaban terdahulu tidak dipulihkan. Jika snapshot berjalan mengandung lisan tetapi katalog terkini berubah, tipe oral tetap dipetakan sebagai PG tanpa opsi.
- **Dampak:** jawaban hilang/harus diulang; attempt server berjalan tidak sesuai tampilan; siswa bisa tersangkut pada soal tanpa pilihan pada kasus snapshot lisan.
- **Prioritas/status/bukti:** **Medium · PERLU PERBAIKAN · S**, ditopang suite yang memastikan hasil belum lengkap tidak disimpan. Resume HTTP/mixed oral belum diuji live.
- **BRD:** FR-DIAG-03..05, FR-PRACTICE-03, Bab 18.2.
- **Rekomendasi:** beri konfirmasi keluar; pulihkan jawaban/index/status attempt atau jelaskan mulai ulang; pertahankan tipe snapshot dan tangani soal lisan secara eksplisit.
- **Lokasi:** `mobile/lib/features/student/student_shell.dart:65,142`; `mobile/lib/features/student/practice/student_practice_pages.dart:526`; `api/app/Http/Controllers/PracticeController.php:42`; `api/app/Services/AttemptQuestions.php:56`.

### AUD-15: Periode laporan tidak membatasi seluruh isi laporan

- **Fitur/alur:** G16 pilih periode → pratinjau.
- **Masalah:** filter waktu hanya diterapkan pada jumlah latihan dan catatan mastery. Diagnostik terbaru, mastery terbaru, dan rekomendasi aktif tetap diambil dari seluruh waktu. Tanggal akhir dari date picker adalah awal hari; perbandingan `isAfter(period.end)` membuang aktivitas sesudah pukul 00.00 pada hari terakhir.
- **Reproduksi:** pilih periode sebelum hasil terbaru; ringkasan masih menunjukkan hasil terbaru itu. Pilih rentang yang berakhir pada hari dengan aktivitas siang/sore; hitungan periode tidak memasukkannya.
- **Dampak:** laporan dapat menampilkan nilai masa depan relatif terhadap periode dan kurang menghitung aktivitas hari terakhir.
- **Prioritas/status/bukti:** **Medium · GAGAL pada logika filter · S**. Belum ada widget test khusus pemilih tanggal pada audit ini.
- **BRD:** FR-REPORT-01..02, Bab 20.3.
- **Rekomendasi:** tetapkan makna “dalam periode” dan “kondisi pada akhir periode”; gunakan batas akhir eksklusif awal hari berikutnya serta timezone konsisten.
- **Lokasi:** `mobile/lib/features/teacher/reports/reports_page.dart:175,214,285,295,309`.

### AUD-16: Grafik “rata-rata kelas” mencampur kelas dan membobot frekuensi latihan

- **Fitur/alur:** G15 → pilihan Rata-rata kelas.
- **Masalah:** tidak ada filter ID kelas; semua histori guru masuk. Rata-rata harian menghitung setiap record, sehingga siswa yang berlatih lebih sering lebih dominan. Contoh: A memiliki tiga record 100, B satu record 0 pada hari sama, grafik menjadi 75; rata-rata dua siswa berdasarkan nilai terakhir adalah 50. Tidak ada filter periode pada G15 sekarang.
- **Reproduksi:** guru mengelola dua kelas dan memiliki beberapa percobaan pada satu siswa/hari; pilih Rata-rata kelas dan telusuri `_chartPoints()`.
- **Dampak:** guru dapat salah mengira grafik mewakili satu kelas atau penguasaan rata-rata per siswa. Data bukan fiktif, tetapi agregasinya tidak sesuai label.
- **Prioritas/status/bukti:** **Medium · PERLU PERBAIKAN · S**.
- **BRD:** FR-PROGRESS-01, Bab 18 G15 dan Bab 20.
- **Rekomendasi:** beri filter kelas/periode, definisikan agregasi per siswa, atau ubah label bila yang dikehendaki memang rata-rata seluruh pengamatan.
- **Lokasi:** `mobile/lib/features/teacher/progress/progress_page.dart:26,41,62,180`; `api/app/Http/Controllers/ProgressController.php:56` juga merata-ratakan pengamatan.

### AUD-17: Hydration histori API tidak mempertahankan seluruh status dan sumber

- **Fitur/alur:** restore/refresh → hasil diagnostik, grafik, rekomendasi.
- **Masalah:** bootstrap data hanya memuat diagnostic/practice completed sehingga waiting-teacher/in-progress tidak dapat ditampilkan pada ringkasan tersebut. Skor aspek diagnostik direkonstruksi dari mastery `source == diagnostik`, bukan snapshot hasil aspek; revisi audio memakai `audio_evaluation`, sehingga skor aspek yang direvisi tidak ikut dipilih. Label histori guru memakai kondisi biner diagnostik atau latihan, sehingga sumber evaluasi audio ditulis Latihan. Histori rekomendasi API hanya memuat yang aktif, berbeda dengan histori lokal.
- **Reproduksi:** telusuri hasil diagnostik yang nilainya direvisi guru lalu hydrate ulang; bandingkan sumber mastery baru dan filter pengisi `aspectScores`. Baca catatan audio pada G15: labelnya Latihan. Belum menjalankan skenario backend tersebut.
- **Dampak:** skor total, aspek, status menunggu, dan asal perubahan sulit direkonsiliasi; guru tidak mendapat jejak keputusan yang lengkap.
- **Prioritas/status/bukti:** **High · PERLU PERBAIKAN/GAGAL pada pemetaan · S**.
- **BRD:** FR-DIAG-05/08, FR-EVAL-02/04, BRL-18, FR-PROGRESS-01.
- **Rekomendasi:** kirim model hasil/aspek/status dan provenance yang eksplisit; tampilkan sumber diagnostik, latihan, evaluasi, dan revisi secara terpisah; jangan menyimpulkan baseline dari sebagian mastery history.
- **Lokasi:** `api/app/Http/Controllers/LearningDataController.php:43,60`; `api/app/Http/Controllers/RecordingController.php:183`; `mobile/lib/features/student/student_demo_store.dart:1207,1224,1234`; `mobile/lib/features/teacher/progress/progress_page.dart:161`.

### AUD-18: Siklus pengelolaan tes belum dapat dituntaskan guru

- **Fitur/alur:** G19 buat tes → G11 aktifkan → perbaiki/tutup → siswa memilih tes.
- **Masalah:** UI hanya membuat draf, mengaktifkan, dan melihat hasil; tidak ada edit draf/ubah urutan/tutup tes. Validasi empat aspek baru saat aktivasi membuat draf tidak lengkap tidak punya jalur edit. Soal lisan disaring. Beberapa tes bisa aktif di kelas yang sama, tetapi siswa selalu memperoleh ID aktif terbesar, termasuk jika sudah diselesaikan sementara tes aktif lain belum.
- **Reproduksi:** simpan draf berisi satu aspek lalu aktifkan; muncul penolakan tetapi tidak ada aksi edit. Buat dua tes aktif pada kelas yang sama; selektor siswa memilih hanya yang terakhir.
- **Dampak:** guru harus membuat tes baru untuk memperbaiki draf; tes aktif lama bisa sulit dijangkau siswa; alur campuran pilihan ganda/lisan BRD tidak tersedia.
- **Prioritas/status/bukti:** **Medium · BELUM TERSEDIA/PERLU PERBAIKAN · S**.
- **BRD:** FR-DIAG-01..06, Bab 18 G11; satu hasil per tes tetap harus dipertahankan.
- **Rekomendasi:** lengkapkan lifecycle tes dan aturan tes aktif per kelas; jangan mencampur tingkat kesulitan dengan tingkat kelas tanpa keputusan kebutuhan yang jelas.
- **Lokasi:** `mobile/lib/features/teacher/diagnostics/diagnostics_pages.dart:65,116,135,209`; `mobile/lib/features/teacher/teacher_demo_store.dart:1020,1080,1083,1103`.

### AUD-19: Pencegahan kebocoran jawaban hanya memeriksa sebagian konten

- **Fitur/alur:** editor/generator soal → approval → siswa membaca/mendengar feedback.
- **Masalah:** validator memeriksa kunci yang tertulis pada prompt, tetapi hint tidak diperiksa; hint yang memberi jawaban eksplisit lolos. Validitas sintaks juga tidak menjamin stimulus/kunci benar secara makna. File `learning_question_bank.dart` memuat emoji kursi dengan kunci “meja”, tetapi bank itu tidak dipakai oleh alur soal aktif yang sekarang memakai `DemoQuestion`; jangan menganggapnya soal produksi yang terbukti tampil.
- **Reproduksi:** T10 membuat soal dengan hint “Jawabannya b.” dan validasi kosong. Isi hint seperti itu di editor, setujui, lalu jawab salah agar hint ditampilkan.
- **Dampak:** anak mendapat jawaban tanpa proses membaca; guru dapat mengira validasi otomatis mencakup kualitas pedagogis. Konten mati/stale juga dapat menyesatkan pemeliharaan selanjutnya.
- **Prioritas/status/bukti:** **Medium · PERLU PERBAIKAN · U/S**.
- **BRD:** FR-MATERIAL-03/04, BRL-06/12; ketentuan khusus audit mengenai kebocoran jawaban.
- **Rekomendasi:** review prompt, stimulus, opsi, kunci, hint, dan teks yang dibacakan sebagai satu unit. Hindari larangan kata yang terlalu luas; validasi otomatis harus membantu review guru, bukan dianggap pemeriksa makna.
- **Lokasi:** `mobile/lib/features/teacher/teacher_demo_store.dart:117,167,220`; `mobile/lib/features/student/practice/student_practice_pages.dart:786`; `mobile/lib/features/student/learning_question_bank.dart:74`; `mobile/test/learning_question_bank_test.dart`.

### AUD-20: Teks dan sejumlah affordance belum memenuhi kebutuhan anak kelas 1–3

- **Fitur/alur:** login, soal, materi, navigasi, pesan bantuan dan hasil.
- **Masalah:** prompt diagnostik 13 sp, latihan 15 sp, petunjuk 11.5–13.5 sp, label tab 9.5 sp; di bawah minimum 18 sp BRD. Pembesaran in-app hanya 1.12 kali. Sampel kontras: muted `#6E7F80` pada `#FFF9EF` **4.00:1**, warning `#C77F1E` pada `#FBF2D4` **2.89:1**, label tab `#78827F` pada putih **3.96:1**. Kontrol simulasi login memiliki minimum tinggi 28, bukan 48 dp. Toolbar latihan selalu “Latihan kata” untuk semua aspek. S5 mengatakan “dengar” tanpa kontrol contoh suara. Istilah “diagnostik”, “aspek”, “indikasi otomatis”, dan “pratinjau” tetap banyak muncul kepada anak.
- **Reproduksi:** bandingkan ukuran/warna kode dan teks saat membuka S1/S3/S5/S6. Kontras dihitung, bukan diperkirakan dari gambar. Foto lama hanya menjadi konteks komposisi.
- **Dampak:** instruksi utama dan label kurang mudah dibaca; anak yang belum lancar membaca membutuhkan pendampingan lebih besar.
- **Prioritas/status/bukti:** **Medium · PERLU PERBAIKAN · S/V + perhitungan**.
- **BRD:** NFR-13 dan Bab 18.1. Anti Slop R-25/R-39 relevan sebagai pemeriksaan tambahan; BRD tetap acuan utama.
- **Rekomendasi:** prioritaskan ukuran instruksi/pilihan/aksi, kontras pesan, target sentuh, nama aspek sesuai konteks, dan bahasa anak. Uji konten kalimat panjang, teks 200%, TalkBack, serta TTS native sebelum menyatakan aksesibilitas lulus.
- **Lokasi:** `mobile/lib/features/student/diagnostic/student_diagnostic_page.dart:152`; `mobile/lib/features/student/practice/student_practice_pages.dart:417,752`; `mobile/lib/features/student/student_shell.dart:169,237`; `mobile/lib/features/auth/login_page.dart:276`; `mobile/lib/features/student/question_audio_button.dart:385`; `mobile/lib/core/theme/app_tokens.dart:14,17,28`.

### AUD-21: Detail siswa belum menyediakan riwayat percobaan latihan yang dapat ditelusuri

- **Fitur/alur:** G3/G12 → G14 → penentuan tindak lanjut guru.
- **Masalah:** G14 menampilkan mastery, hasil diagnostik, rekomendasi, dan rekaman. Tidak ada daftar attempt latihan dengan materi, waktu, nomor percobaan, jawaban, dan snapshot. G15 menampilkan histori mastery, bukan pengganti rincian attempt. API memiliki endpoint histori tetapi UI tidak memakainya.
- **Reproduksi:** selesaikan beberapa latihan siswa, masuk guru dan buka detail siswa; tidak ada daftar percobaan yang menjelaskan mengapa skor berubah.
- **Dampak:** guru tidak dapat menilai apakah kesulitan berasal dari soal, materi, atau pengulangan tertentu; keputusan override kurang didukung bukti.
- **Prioritas/status/bukti:** **Medium · BELUM TERSEDIA pada detail UI · S**.
- **BRD:** FR-PRACTICE-07, Bab 18 G14, Bab 20.3.
- **Rekomendasi:** sediakan riwayat attempt yang scoped dan bertanggal beserta rincian relevan; pertahankan snapshot meski bank soal berubah.
- **Lokasi:** `mobile/lib/features/teacher/students/students_pages.dart:649,686,713`; `api/routes/api.php` rute `guru/siswa/{id}/latihan`; `mobile/lib/features/student/student_demo_store.dart:156,1182`.

### AUD-22: Guru tanpa kelas dapat mengisi form yang tidak bisa disimpan

- **Fitur/alur:** akun guru baru → tambah siswa; pengelolaan tahun ajaran.
- **Masalah:** form memilih kelas `-1` bila daftar kosong, tanpa validator kelas atau aksi membuat kelas lebih dahulu. `saveStudent()` mengembalikan void dan berhenti ketika kelas tidak sah; pemanggil tetap `Navigator.pop()`. Tahun ajaran pada `saveClass()` selalu `2026/2027`, form tidak menyediakannya, dan cek nama duplikat tidak mempertimbangkan tahun.
- **Reproduksi:** guru belum memiliki kelas, isi nama/username/password/wali valid, simpan; store tidak menambah siswa tetapi halaman ditutup. Telusuri pembuatan kelas untuk tahun ajaran lain.
- **Dampak:** guru kehilangan isian tanpa sebab jelas; pengelolaan kelas lintas tahun tidak sesuai kebutuhan.
- **Prioritas/status/bukti:** **Medium · GAGAL/PERLU PERBAIKAN · S**. Kasus save form kosong ini belum direproduksi melalui widget.
- **BRD:** FR-STUDENT-01, FR-CLASS-01, Bab 18 keadaan kosong.
- **Rekomendasi:** arahkan guru membuat kelas sebelum mengisi siswa; kembalikan hasil simpan yang eksplisit; dukung tahun ajaran dan keunikan sesuai BRD.
- **Lokasi:** `mobile/lib/features/teacher/students/students_pages.dart:441,525,616`; `mobile/lib/features/teacher/teacher_demo_store.dart:789,833`; `mobile/lib/features/teacher/classes/classes_page.dart:186`.

### AUD-23: Generator, password, dan ekspor masih demonstrasi, bukan hasil operasional

- **Fitur/alur:** G8/G10 → review draf; reset siswa/ganti password guru; G16 ekspor.
- **Masalah:** generator materi membuat template lokal; generator soal membuat prompt tanpa opsi/kunci atau target lisan sehingga draf perlu dilengkapi manual sebelum dapat disetujui. Reset password siswa hanya snackbar; ganti password guru hanya simulasi. Ekspor tidak menghasilkan file. PDF server yang tersedia hanya tabel tanggal/nama/kelas/aspek/skor, belum kompilasi diagnostik, latihan, evaluasi, komentar/saran, dan pernyataan non-diagnosis seperti BRD.
- **Reproduksi:** tekan masing-masing aksi dan telusuri handler; draft soal generated gagal validasi hingga diisi lengkap; tidak ada pemanggilan endpoint generator/password/report dari handler terkait.
- **Dampak:** fitur tampak dapat dicoba tetapi tidak menyelesaikan pekerjaan guru. Label simulasi pada sebagian layar sudah jujur; matriks ini tidak menyebut layanan backend tidak ada.
- **Prioritas/status/bukti:** **Medium · SIMULASI / BELUM TERSEDIA dari UI · S**.
- **BRD:** FR-AI-01..02, FR-STUDENT-05, FR-AUTH-04, FR-REPORT-01..02, Bab 20.3, BRL-21.
- **Rekomendasi:** pertahankan penandaan simulasi yang jelas, hindari pesan keberhasilan operasional, dan hubungkan aksi ke layanan yang diuji sebelum digunakan nyata. Lengkapi isi laporan sesuai tujuan guru.
- **Lokasi:** `mobile/lib/features/teacher/materials/materials_pages.dart:670`; `mobile/lib/features/teacher/questions/questions_pages.dart:809`; `mobile/lib/features/teacher/students/students_pages.dart:599`; `mobile/lib/features/teacher/profile/profile_page.dart:275`; `mobile/lib/features/teacher/reports/reports_page.dart:259`; `api/resources/views/report.blade.php:1`.

### AUD-24: Pindah kelas tidak merekonsiliasi konteks rekomendasi aktif

- **Fitur/alur:** guru memberi override → siswa dipindah ke kelas lain milik guru sama → siswa menyelesaikan materi rekomendasi.
- **Masalah:** endpoint transfer hanya mengubah membership/current_class. Rekomendasi tetap menyimpan class lama. Practice `start()` hanya mengaitkan recommendation ID bila class sama dengan kelas saat ini. `PracticeProgress` mempertahankan override aktif jika ID berbeda dari recommendation attempt; akibatnya override lama dapat tetap aktif walaupun materinya selesai. Demo tidak memakai persyaratan class yang sama sehingga perilakunya berbeda.
- **Reproduksi:** telusuri override untuk kelas A, transfer siswa ke B, start materi yang sama di B, finish; recommendation ID attempt null sementara override lama masih aktif, sehingga cabang penjaga override menghentikan penggantian rekomendasi. Ini reproduksi melalui penelusuran kode, belum uji DB.
- **Dampak:** siswa dapat terus menerima rekomendasi lama, sementara histori/profil sudah berada di kelas baru. Kebijakan akses histori kelas lama vs kelas saat ini juga perlu dinyatakan dan diuji konsisten.
- **Prioritas/status/bukti:** **High · GAGAL pada kombinasi alur yang ditelusuri · S**.
- **BRD:** FR-CLASS-03, FR-PRACTICE-06, BRL-03/18.
- **Rekomendasi:** rekonsiliasi/reterbitkan rekomendasi aktif saat transfer, pertahankan snapshot histori, dan uji scope guru serta penyelesaian override setelah perpindahan.
- **Lokasi:** `api/app/Http/Controllers/StudentAdminController.php:111`; `api/app/Http/Controllers/PracticeController.php:53`; `api/app/Services/PracticeProgress.php:46`; `mobile/lib/features/student/student_demo_store.dart:1041`.

### AUD-25: Pembaruan data dan keadaan sesi jaringan belum jelas bagi pengguna

- **Fitur/alur:** login/restore → guru/siswa membuka halaman → logout saat koneksi gagal.
- **Masalah:** refresh data hanya dipanggil ketika sesi dimulai dan selesai latihan API; navigasi dashboard/evaluasi tidak memuat ulang atau menawarkan refresh. Pengguna tidak otomatis melihat perubahan server dari perangkat lain. Login mempunyai guard `busy` tetapi tombol tidak berubah menjadi loading/disabled. Logout API gagal selain 401 mempertahankan token dan identitas, tanpa pilihan keluar lokal. Pesan 401 diarahkan welcome tanpa pesan sesi berakhir. `clear()` menghapus identitas tetapi tidak langsung membersihkan store yang terisi akun sebelumnya; route guard membatasi akses dan login sukses melakukan load ulang, sehingga audit tidak menyimpulkan ada kebocoran lintas akun yang telah terbukti.
- **Reproduksi:** telusuri semua pemanggilan `LearningSession.refresh()`; putuskan layanan saat login/logout dalam skenario uji jaringan terpisah. Belum dilakukan terhadap server pada audit ini.
- **Dampak:** tampilan dapat usang tanpa penjelasan; ketukan terlihat tidak merespons; pengguna perangkat bersama sulit memastikan dirinya keluar saat jaringan gagal.
- **Prioritas/status/bukti:** **Medium · PERLU PERBAIKAN · S**.
- **BRD:** FR-AUTH-02/03, FR-SISWA-01, FR-GURU-01, Bab 18.2.
- **Rekomendasi:** tetapkan strategi refresh/staleness, indikator request dan retry, feedback kedaluwarsa, serta kebijakan logout lokal/server yang jelas dan teruji. Bersihkan cache akun sesuai lifecycle sesi.
- **Lokasi:** `mobile/lib/core/api/learning_session.dart:14,35,54,65,71`; `mobile/lib/core/api/bacatepat_api.dart:33,129`; `mobile/lib/features/auth/login_page.dart:44,248`; `mobile/lib/features/student/audio/student_audio_page.dart:885`.

## F. Masalah lintas fitur

### 1. Sumber data yang berbeda menghasilkan kesan satu sistem yang belum utuh

| Rantai aktivitas | Yang sudah terhubung | Titik putus dan akibat |
|---|---|---|
| Login → profil → data akun | Identitas, route guard, dan pemetaan profil ada. T01 mempertahankan pemisahan dua siswa dalam satu proses demo. | Login API tidak menjadikan semua tindakan berikutnya persisten. Mutasi guru tetap lokal dan dapat ditimpa bootstrap berikutnya (AUD-02, AUD-25). |
| Diagnostik → baseline → rekomendasi → guru | Demo menyimpan hasil per siswa/tes, memperbarui mastery dan membuat rekomendasi yang dibaca halaman terkait. | Feedback sebelum komit merusak nilai baseline; kontrak API tidak dapat dipakai S3. Hasil yang telah selesai tidak dapat dibuka ulang lewat kartu yang seharusnya menuju hasil diagnostik (AUD-01, AUD-05, AUD-10). |
| Materi → soal → attempt | Selektor demo mengaitkan ID materi/aspek/level dan menyaring soal; attempt selesai menyimpan snapshot soal dan opsi. | Status materi aktif belum menjamin latihan tersedia. Metadata materi saat sesi berjalan masih dapat berubah, sehingga snapshot soal saja belum cukup menjaga makna hasil (AUD-07, AUD-11). |
| Jawaban → skor → ringkasan → mastery | Skor demo dan completion token bekerja pada kasus yang diuji; penyelesaian tidak lengkap ditolak. | Label mastery tidak mengikuti hasil; data API menghilangkan hitungan jawaban dan warna feedback tidak memakai hasil penilaian server (AUD-06, AUD-09). |
| Riwayat → aturan adaptif → rekomendasi berikut | Model demo memiliki baseline, streak, promosi/penurunan, pendampingan, serta teacher override. | Implementasi PHP berbeda pada urutan riwayat, pengulangan materi dan pemilihan aspek/level. Materi kosong dapat diterjemahkan sebagai keberhasilan, bukan kebutuhan tindakan guru (AUD-06, AUD-11, AUD-12). |
| Rekaman → antrean guru → evaluasi → penguasaan | Antarmuka simulasi setiap tahap tersedia, termasuk validasi skor dan keadaan menunggu. | Kirim tidak membuat rekaman; antrean memakai seed. Simpan evaluasi tidak memicu mastery/rekomendasi. Revisi audio dari API juga tidak dipetakan konsisten ke histori (AUD-03, AUD-04, AUD-17). |
| Aktivitas → grafik → laporan → keputusan guru | Grafik menggunakan mastery bertanggal; laporan menyediakan pemilihan siswa/kelas/periode. | Rata-rata kelas belum mengukur rata-rata siswa di satu kelas; periode laporan tidak berlaku untuk seluruh isinya; PDF dari UI belum terbentuk. Guru tidak dapat menelusuri detail attempt dari profil siswa (AUD-15, AUD-16, AUD-21, AUD-23). |
| Override → pindah kelas → penyelesaian rekomendasi | Transfer menyimpan perubahan kelas; override demo mempunyai alasan dan aturan pertahanan. | Recommendation ID pada attempt dapat tidak lagi terhubung sesudah transfer di server, membuat override tetap aktif. Identitas siswa benar saja belum menjamin konteks kelas/rekomendasi benar (AUD-24). |

Kesalahan yang paling mudah disalahartikan adalah **“tidak ada rekomendasi” = “sudah menguasai semua aspek”**. Penyebab sebenarnya bisa berupa kekurangan materi yang cocok, baseline belum ada, atau masalah pemetaan. Tampilan perlu membedakan penyebab tersebut karena tindakan lanjutnya berbeda: mengerjakan tes, menunggu guru menyiapkan materi, mencoba memuat ulang, atau melanjutkan pengayaan. T01 membuktikan kasus kekurangan materi, bukan kegagalan algoritma menghitung mastery.

### 2. Integritas identitas, riwayat, dan batas akses

| Data/konteks | Bukti positif | Batas kesimpulan dan pekerjaan verifikasi berikutnya |
|---|---|---|
| Akun aktif dan profil siswa | Store memeriksa identitas user/student dan status aktif; route tidak cukup hanya memiliki nama peran. | Belum menguji pencabutan token serta perubahan status akun pada perangkat yang sedang login melalui HTTP. |
| Riwayat antarsiswa | T01: login Siti tidak menampilkan hasil latihan Andi; histori Andi tetap tersimpan. Suite model juga memeriksa identitas dan scope. | Ini bukti isolasi skenario demo, bukan sertifikasi seluruh endpoint atau cache lintas proses. |
| Cakupan guru | Filter guru dan penjaga detail/hasil/override ditemukan pada Flutter; controller memakai scope terkait. | Perlu pengujian dua guru melalui endpoint nyata, termasuk ID yang dimanipulasi dan histori siswa yang berpindah kelas. Tidak ditemukan bukti runtime kebocoran yang boleh dinyatakan sebagai fakta. |
| Riwayat diagnostik dan latihan | Jenis aktivitas dipisahkan pada model; hasil diagnostik sekali per tes dan latihan baru bernomor percobaan. | S8 tidak menyediakan riwayat diagnostik; bootstrap hanya membawa aktivitas selesai, sehingga status berjalan/menunggu tidak terwakili lengkap. |
| Snapshot dan duplikasi | Edit soal tidak mengubah snapshot yang diuji; token penyelesaian sama tidak menambah hasil kedua. | Metadata materi yang berubah saat sesi dan pemulihan attempt server belum aman/teruji penuh. Retry jaringan paralel dan konkurensi database belum diuji. |
| Mastery dan evaluasi | Nilai demo dihasilkan dari hasil diagnostik/latihan yang diselesaikan, bukan progres latihan awal fiktif. | Rekaman seed, label mastery statis, pembobotan grafik, dan mapping evaluasi dapat mengaburkan sumber nilai. Revisi harus tetap dapat ditelusuri ke aktivitas asal. |
| Logout/refresh | Logout demo menghapus identitas; login berikutnya memilih data akun yang sesuai. Generasi sesi membatasi hasil refresh yang sudah kedaluwarsa. | Cache tidak langsung dikosongkan oleh `clear()`. Kegagalan logout API dan data usang membutuhkan kebijakan UI serta uji jaringan khusus. |

Tidak ada dasar untuk menyatakan semua data dummy bocor ke akun API. Yang terbukti adalah antrean rekaman demo sudah berisi seed sebelum aktivitas baru, beberapa mutasi hanya hidup di memori, dan beberapa hasil server dipetakan tidak lengkap. Ketiganya perlu dibedakan saat mempresentasikan produk maupun menilai hasil uji pengguna.

### 3. Hal yang sudah mendukung perjalanan pengguna

- Route guard, validasi login, dan pemisahan identitas menyediakan dasar navigasi yang masuk akal. Uji lengkap siswa benar-benar melewati login sampai logout dan pergantian akun.
- Latihan pilihan ganda demo mengunci jawaban setelah dipilih, menolak penyelesaian tidak lengkap, menyimpan snapshot, dan membedakan submit ulang dari percobaan baru.
- Dasar aturan adaptif dan override guru sudah tersedia serta memiliki pengujian model. Perbaikan perlu menjaga perilaku yang telah terbukti ini dan menyamakan kontrak lintas mode.
- Banyak keadaan kosong dan label simulasi sudah ada. Masalahnya adalah beberapa pesan menarik kesimpulan keliru atau belum memberi tindakan berikut yang sesuai.
- Hubungan hasil diagnostik guru → detail siswa → rekomendasi tersedia. Hambatan terbesar untuk pekerjaan guru adalah persistensi, penelusuran riwayat, dan ketepatan ringkasan, bukan ketiadaan seluruh halaman.

## G. Rekomendasi urutan perbaikan

Urutan ini adalah usulan untuk dipilih setelah laporan ditinjau. Tidak ada perubahan implementasi yang dilakukan. Critical/High perlu dituntaskan sebelum hasil aplikasi dipakai sebagai data belajar nyata; fitur tambahan tidak menggantikan penyelesaian masalah tersebut.

| Kelompok | Urutan dan temuan terkait | Hasil yang perlu dibuktikan sebelum dinyatakan selesai |
|---|---|---|
| **1. Penghambat penggunaan aplikasi** | Pulihkan alur diagnostik API (AUD-01), hilangkan asumsi ID 1 pada laporan (AUD-08), dan sambungkan mutasi inti guru yang dibutuhkan skenario uji (AUD-02). Untuk uji yang mencakup membaca lisan, rekaman nyata wajib tersedia lebih dahulu (AUD-03). | Akun baru dengan ID sembarang dapat dibuat/dikelola, menjalankan tes, dan melihat hasil sesudah login ulang. Guru dan siswa pada sesi terpisah melihat perubahan yang sama. Rekaman yang dikirim menjadi satu item antrean yang dapat diputar. |
| **2. Kesalahan alur dan data** | Benahi komit jawaban diagnostik, label mastery, hitungan/feedback API, dan konsistensi snapshot sesi (AUD-05, AUD-06, AUD-07, AUD-09). Lanjutkan kesiapan materi, kesetaraan adaptif, evaluasi/revisi, serta transfer/override (AUD-11, AUD-12, AUD-04, AUD-17, AUD-24). | Jawaban pertama yang dinilai menghasilkan baseline sah; skor 0 tidak menyatakan dikuasai; materi kosong mempunyai status khusus. Satu rangkaian riwayat menghasilkan keputusan yang sama di model dan server. Perubahan konten/kelas tidak mengubah arti hasil lama atau mengunci override selamanya. |
| **3. Masalah UX yang membingungkan** | Perjelas tujuan hasil diagnostik, kebijakan latihan bebas, keluar/lanjut sesi, kelas kosong, serta refresh dan sesi gagal (AUD-10, AUD-13, AUD-14, AUD-22, AUD-25). Periksa seluruh hint agar tidak memberikan jawaban (AUD-19). | Pengguna mengetahui tindakan berikut, konsekuensi keluar, alasan latihan belum tersedia, dan hasil simpan sebenarnya. Guru tanpa kelas dapat mencapai langkah membuat kelas tanpa kehilangan isian secara diam-diam. |
| **4. Inkonsistensi visual dan navigasi** | Dahulukan keterbacaan dan target sentuh siswa, nama aspek/toolbar, bahasa instruksi, serta navigasi tes guru (AUD-20, AUD-18). Selaraskan label/filter grafik dengan makna datanya (AUD-16). | Instruksi/aksi memenuhi batas BRD; teks panjang dan pembesaran tidak memotong kontrol; TTS dan TalkBack diuji pada Android. Guru dapat mengenali status tes dan menemukan tindakan lifecycle yang benar. |
| **5. Penyempurnaan tambahan** | Lengkapi rincian attempt guru, filter periode menyeluruh, generator, password/reset, serta PDF (AUD-21, AUD-15, AUD-23). | Riwayat dapat ditelusuri sampai aktivitas asal; laporan hanya menyimpulkan data sesuai periode dan scope; ekspor menghasilkan berkas lengkap. Generator memberi draf valid yang tetap membutuhkan review guru. |

Kelompok 5 bukan berarti password operasional atau laporan boleh tetap pura-pura berhasil dalam rilis. Jika fitur itu termasuk cakupan rilis/uji yang dipilih, integrasinya menjadi prasyarat untuk skenario tersebut. Label simulasi harus tetap jelas sampai hasil operasional benar-benar tersedia.

### Paket verifikasi setelah perbaikan dipilih

1. **Perjalanan siswa pada API uji terisolasi:** akun baru → diagnostik → hasil tersimpan → rekomendasi → materi → latihan → mastery/riwayat → rekomendasi berikut → logout/login ulang. Sertakan nilai 0, 59, 60, 79, 80, 100 dan materi yang tidak tersedia.
2. **Perjalanan guru dan siswa pada sesi terpisah:** buat kelas/siswa/materi/soal/tes → siswa mengerjakan → guru melihat hasil/detail → override → siswa menyelesaikan → override berakhir sesuai aturan. Ulangi setelah pindah kelas dalam scope yang diizinkan.
3. **Integritas attempt:** keluar di tengah sesi, kembali, kirim dua kali, putus jaringan sebelum/sesudah respons, edit/arsip materi serta soal selama pengerjaan. Pastikan tidak ada hasil ganda, penyelesaian palsu, atau snapshot berubah.
4. **Rekaman dan revisi:** izin mikrofon ditolak/diizinkan, batas durasi/ukuran, unggah gagal/ulang, antrean pending, evaluasi, revisi skor, mastery history, dan laporan. Gunakan berkas uji serta akun sintetis.
5. **Akses dan sesi:** dua guru/dua siswa, ID di luar scope, akun nonaktif, token kedaluwarsa, logout tanpa jaringan, serta pemuatan ulang data setelah berganti akun. Periksa UI dan endpoint.
6. **Keterpahaman pada perangkat:** Android yang memenuhi target BRD, layar kecil, teks 200%, konten panjang, audio native, dan pembaca layar. Setelah hambatan inti selesai, observasi tugas nyata bersama guru serta anak dengan pendamping; ukur bagian yang membutuhkan bantuan, bukan hanya jumlah layar yang terbuka.

## H. Kesimpulan

**Penilaian: masih membutuhkan perbaikan alur utama.** BacaTepat sudah mempunyai fondasi alur pilihan ganda demo yang terhubung, penjagaan identitas, riwayat, snapshot, dan model adaptif yang dapat diuji. Tidak perlu menyimpulkan seluruh aplikasi harus ditulis ulang. Namun keberhasilan demo dalam satu proses belum mewakili sistem pembelajaran yang persisten dan dapat digunakan guru serta siswa secara bersamaan.

Ada **25 temuan: 1 Critical, 12 High, dan 12 Medium**. Yang paling mendesak adalah diagnostik API, kebenaran penilaian/label hasil, persistensi tindakan guru, serta sambungan rekaman/evaluasi ke penguasaan. Masalah ini dapat mengubah keputusan pendidikan atau menghambat perjalanan utama, sehingga tidak cukup ditutup dengan perapian visual.

Untuk **evaluasi antarmuka terbatas dengan pendamping**, prototipe bisa digunakan dengan skenario demo yang dinyatakan jelas, tanpa memakai skornya sebagai bukti kemampuan siswa. Untuk **uji pengguna end-to-end pada sistem sebenarnya**, prasyarat kelompok 1–2 dan jalur yang termasuk cakupan uji harus selesai serta diuji kembali. Untuk **penggunaan operasional**, bukti HTTP/database, perangkat Android, suara native, akses lintas akun, dan persistensi masih diperlukan.

Audit berhenti pada laporan ini. Kode aplikasi, desain, navigasi, SQL, dan database tidak diperbaiki atau diubah; file uji tambahan bersifat sementara dan dihapus. Perubahan pada lima file registrant/plugin desktop yang sudah ada sebelum audit tetap dipertahankan.


