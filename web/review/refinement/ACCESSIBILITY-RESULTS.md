# Accessibility Results

## Dua temuan kontras: selesai

Pengukuran menggunakan luminansi relatif sRGB, tanpa membulatkan sebelum menentukan PASS. Warna akhir juga diperiksa melalui `getComputedStyle` di Chrome. Acuan [WCAG 2.2 SC 1.4.3](https://www.w3.org/WAI/WCAG22/Understanding/contrast-minimum.html): teks normal minimal 4,5:1. [Data lengkap delapan pasangan](contrast.json).

| Elemen | Foreground/background sebelumnya | Rasio awal | Foreground/background akhir | Rasio akhir |
|---|---|---:|---|---:|
| Siswa: `.muted`, `small`, caption, deskripsi, versi, label grafik | `#677f84 / #faf8ef` | 3,991 | `#5b7378 / #fbf8f0` | 4,747 |
| Guru: elemen muted yang sama | `#627b97 / #f5f8fd` | 4,110 | `#58718d / #f5f8fc` | 4,737 |
| Siswa pada panel mint | — | — | `#5b7378 / #edf6f0` | 4,568 |
| Guru pada panel biru muda | — | — | `#58718d / #eef4fa` | 4,555 |

Kedua warna tetap dalam keluarga hue existing. Teks navigasi nonaktif dan placeholder sekarang memakai token muted yang sama; ukuran/komposisi dipertahankan. Pasangan pada paper/sidebar juga lulus (lihat JSON).

## Keyboard, feedback dan motion

- **Diperbaiki:** skip link sebelumnya mengubah hash menjadi `#main` dan masuk router; kini Enter memfokuskan main dengan route tetap.
- **Diperbaiki:** render ulang filter/kartu alfabet sebelumnya kehilangan fokus. Space pada filter dan Enter pada huruf sekarang mempertahankan fokus. Navigasi batas memakai kartu aktif apabila tombol menjadi disabled.
- **Diperbaiki:** dialog memakai `aria-labelledby`; nama “Ubah profil” terbukti pada AX tree Chrome. Switch mempunyai nama dan checked state pada AX tree Chrome/Edge.
- **PASS aktual Chrome/Edge:** outline solid 3px pada switch setelah keyboard; Space mengubah preferensi; Escape menutup dialog dan mengembalikan fokus; dialog tetap di viewport.
- **PASS aktual Chrome/Edge:** animasi waveform aktif saat playback dan menjadi `none` pada emulasi `prefers-reduced-motion: reduce`. Preferensi aplikasi tetap bekerja; pseudo-element juga menghormatinya.
- **PASS aktual:** status audio loading/playing/replay/error, status recording dan tombol disabled mengikuti media yang sebenarnya. Error decode kini mempertahankan kode; replay setelah 404 berhasil.

Focus indicator tetap menggunakan accent existing; acuan [SC 2.4.7](https://www.w3.org/WAI/WCAG22/Understanding/focus-visible.html). Tombol kembali mempunyai accessible name “Kembali”; SVG dekoratif disembunyikan dari pembaca layar.

## Batas bukti

AX tree dan keyboard otomatis bukan pengujian pengguna screen reader. Audit manual lengkap NVDA/Narrator/VoiceOver/TalkBack tetap **SKIP**. Tidak mengklaim kepatuhan WCAG penuh, seluruh pasangan warna aplikasi atau seluruh batas kontrol sudah diaudit. Border input dan track switch yang pucat masih mengikuti acuan visual dan perlu evaluasi non-text contrast tersendiri sebelum klaim AA menyeluruh. Naturalitas audio tidak diuji ulang atau diklaim dari automation.
