# Welcome experience BACATEPAT

3 Desember 2026. Implementasi web dan Flutter selesai dalam scope welcome. **Publikasi tetap HOLD.**

## Konsep dan perilaku

**From Letters to Meaning: pasangan baca menjadi identitas.** Tiga arah yang dipertimbangkan: garis baca yang menyambung huruf; ruang negatif dari huruf; pasangan **ba / ca** yang bertemu pada dua bidang putih logo. Arah ketiga dipakai: paling langsung menghubungkan aktivitas membaca dengan bentuk logo asli, tanpa ilustrasi atau logo pengganti.

Lima babak, **4.200 ms**: huruf terpisah → pasangan ba/ca → stroke dua bidang logo dan aksen emas → logo/wordmark PNG asli → “Setiap huruf, sebuah awal.” dan transisi ke halaman existing. Tidak ada audio, loop, video, partikel, gradient, API baru, atau dependency baru.

- **Web:** komposisi horizontal lebar, koreografi portrait tersendiri pada layar sempit, CSS transform/opacity dan SVG stroke. Overlay tidak memiliki route. Sekali per tab/sessionStorage; reload/navigasi berikutnya melewati intro. Token sesi atau hash selain `/` melewati intro. Storage yang tidak dapat digunakan juga melewati intro.
- **Flutter:** huruf bermula pada dua tingkat portrait, bertemu di tengah, lalu CustomPainter menggambar bentuk logo. AnimationController, clip reveal logo asli, SafeArea, dan observer lifecycle/route. Sekali per proses aplikasi; hanya `/welcome` tanpa identitas aktif dibungkus. Bootstrap session restoration existing tidak diubah.
- **Lewati** tersedia sejak awal. Web memiliki focus trap satu tombol, Escape, inert pada konten di bawahnya dan focus restoration. Flutter memakai tombol native/autofocus/Escape. Reduced motion menampilkan identitas statis sekitar **650 ms**. Pada perubahan preferensi, navigasi atau lifecycle tidak aktif, intro dihentikan. Controller Flutter dibersihkan ketika widget dilepas.
- Timer welcome Flutter existing tetap menuju login siswa. Halaman itu baru dipasang pada transisi akhir intro; intro tidak menghabiskan timer halaman secara tersembunyi. Tombol siswa/guru serta tujuan navigasinya tidak diubah.
- Kegagalan aset logo menutup intro. Tidak ada request tambahan ke layanan eksternal atau pemutaran audio.

## File terkait

| Jenis | File |
| --- | --- |
| Baru | `web/src/welcome-motion.js`, `mobile/lib/app/signature_welcome.dart` |
| Integrasi kecil | `web/src/app.js`, `web/src/styles.css`, `mobile/lib/app/app_router.dart` |
| Tes | `web/test/core.test.mjs`, `mobile/test/signature_welcome_test.dart`, `mobile/test/widget_test.dart` |
| Tool QA | `web/tool/welcome_qa.py`, `web/tool/welcome_flutter_review.py` |

Tes welcome existing mengisolasi halaman di bawah overlay; lifecycle intro diuji terpisah. Tidak mengubah halaman pembelajaran/login/profil maupun backend.

## Hasil aktual

**67 pemeriksaan/tes PASS, 0 FAIL** pada run akhir, ditambah lint/analyzer dan dua build PASS. Jumlah tersebut mencampur tes unit/widget dengan pemeriksaan browser, bukan 67 alur end-to-end independen. [Ringkasan mesin](test-results.json).

| Pengujian yang dijalankan | Hasil |
| --- | --- |
| `npm test` | 17 PASS, termasuk guard first entry dan regresi audio/single playback existing |
| `flutter test test/signature_welcome_test.dart` | 10 PASS: first/repeat, skip, completion, reduced motion, background, identitas aktif, login deep link, perpindahan route, 320×568 / 390×844 / 844×390 |
| `flutter test test/widget_test.dart --name 'cold app launch\|Welcome advances'` | 2 PASS: timer/login dan pemilihan role existing |
| Chrome + Edge aktual, bundle QA | 36 PASS: first/repeat, sesi login QA aktual, login deep link, Escape, inert/focus restoration, reduced motion, 320/390/768/1200 px, route cleanup, handler pagehide, tanpa autoplay, console bersih dan logo 404 fail-open. [Bukti](browser-results.json) |
| Flutter Web aktual, 390×844 | 2 PASS: completion ke welcome existing, console bersih. [Bukti](flutter-browser-results.json) |
| `npm run lint`, `npm run build` dengan `APP_ENV=qa` | PASS; tidak ada TypeScript |
| Flutter analyzer pada router/widget/tes baru | PASS, no issues |
| Flutter Web release-mode **QA demo**, base-href `/build/welcome-qa/` | PASS, `mobile/build/welcome-qa/`; bukan rilis production atau validasi native |

Build awal memberi peringatan dry-run Wasm dari dependency existing `flutter_tts`; build JavaScript berhasil. Build final menggunakan `--no-wasm-dry-run`, tidak mengganti dependency atau mengaktifkan TTS.

Percobaan harness sebelum run akhir mencakup hash-only navigation yang tidak melakukan cold reload, batas completion tepat pada 650 ms yang membutuhkan frame berikutnya, filter `--plain-name` yang tidak menerima regex, serta base-href bundle QA yang belum sesuai subfolder. Tool/test diperbaiki; percobaan tersebut tidak dihitung sebagai PASS. Preferensi reduced motion terbukti terbaca benar, bukan bug pembacaan preferensi.

## Visual dan performa

Lima PNG berikut berasal dari rendering aktual, disimpan langsung di folder laporan ini tanpa folder screenshot tambahan:

- [Web discovery](web-discovery.png), [web identity](web-identity.png), [web portrait](web-phone-identity.png).
- [Flutter discovery](flutter-discovery.png), [Flutter identity](flutter-identity.png).

Review memperbaiki pembesaran logo desktop: dibatasi pada lebar asli 346 px; stroke transisi diselaraskan dengan ukuran dan posisi logo. Arimo, palette dan gambar logo asli digunakan kembali.

Sampel `requestAnimationFrame` headless pada mesin lokal: Chrome **263 interval, p95 16,8 ms**, Edge **263 interval, p95 16,7 ms**; keduanya **0 interval >33,4 ms** dan tidak ada long task tercatat dalam jendela observasi. Browser dijalankan dengan `--disable-gpu` oleh tooling existing. Angka ini mengukur interval callback browser, **bukan** jaminan compositor/native 60 FPS, Web Vitals lapangan, atau profiling memori. Flutter native/frame timings dan uji kebocoran memori jangka panjang belum diukur.

## Perlindungan existing

[protection.json](protection.json): dari baseline 143 file produk existing, hanya tiga file integrasi yang berubah; **140 file lain identik**, termasuk seluruh backend, konfigurasi, helper audio, session bootstrap dan inventaris navigasi. Dua file implementasi welcome baru berada di luar hitungan baseline.

- **52/52 SHA-256** cocok dengan baseline hardening pada source, bundle web dan bundle Flutter QA. Tidak meregenerasi atau mengubah audio.
- **31 pola route web** tetap ada. Mobile tetap **30 route pada NavigationPlan + `/welcome` = 31**, tanpa route baru.
- Tidak melakukan migrasi, deployment, perubahan data bisnis pengguna, aktivasi retensi/penghapusan, atau perubahan izin distribusi Sofia. Login browser menggunakan akun demo pada API QA yang marker-nya diverifikasi `bacatepat_qa_20261203:3308`.

## Anti-slop delivery gate, scope welcome

Design read: pembuka untuk pembelajar pemula, hangat dan terarah dari bentuk asli BACATEPAT. Dial **ENERGY 2 / RHYTHM 3 / MOTION 3**; arah huruf → pasangan → logo dinyatakan sebelum perubahan kode. Angka dial didokumentasikan di laporan ini.

| Gate | Status dan bukti |
| --- | --- |
| Hard: konten/aset/claim (R-02/17/18/23/28/36/37/38) | PASS: dua kalimat Indonesia, aset logo existing, tidak ada data/testimoni/claim fiktif; metrik aktual dan batasnya di atas |
| Hard: layout/kontras/input (R-03/24/25/26/32/34/39) | PASS dalam scope yang diuji: tombol native ≥48 px, warna deep teal/cream existing, focus/keyboard dan empat viewport browser PASS, reduced motion PASS; tidak menambah theme atau navigasi |
| Hard: state/runtime/media (R-27/33/35/40) | PASS: source lokal, fail-open logo 404 diuji, dua build dan click/keyboard skip aktual, dimensi logo eksplisit dan prioritas tinggi; tidak ada third-party script |
| Purpose (R-01/04/06/07/08/09/10/12/13/14/19/22) | PASS: Arimo mengikuti brand; dua stroke menelusuri bidang logo; emas hanya aksen asal logo; panah menunjukkan melewati intro. Tidak memakai efek/template lainnya |
| Liveliness | PASS: focal point bergeser huruf → pasangan → identitas, whitespace menjadi ruang pertemuan, motif dua bidang logo; lima babak berhenti pada akhir, tanpa loop |
| Craft/locks (C-1…C-5, R-05/11/15/16/20/21/29/30/31) | PASS dalam scope: satu kontrol jelas dengan handler nyata, palette dan logo asli, dua komposisi, visual review lima frame, tanpa klaim kesempurnaan atau kloning brand lain |

## Batas validasi dan menjalankan

**SKIP:** Android fisik (tidak terdeteksi melalui `flutter devices`), iOS (Windows/tidak ada perangkat), dan screen reader manual NVDA/VoiceOver. Semantics/focus diuji otomatis; tidak mengklaim kepatuhan aksesibilitas penuh. Flutter sesi aktif diuji pada gate identitas widget; bootstrap restore API tidak diubah dan tidak diuji ulang end-to-end pada native. Handler pagehide web dipicu oleh tes; OS background aktual diuji pada widget lifecycle, bukan perangkat fisik. Tidak membuat APK distribusi atau signing credentials.

Web: `cd web; npm run dev`, buka root pada tab baru tanpa sesi. Intro muncul sekali per sesi tab; untuk review ulang hapus hanya key `bacatepat.signature.seen` melalui DevTools. Flutter QA lokal: `flutter run --dart-define=BACATEPAT_DEMO=true`, lakukan cold restart; hot reload tidak menghapus flag proses. Gunakan konfigurasi API existing untuk pengujian aplikasi terintegrasi. Tidak ada kredensial atau domain production yang ditambahkan.
