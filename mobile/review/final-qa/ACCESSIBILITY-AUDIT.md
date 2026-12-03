# Accessibility dan responsive

Acuan [WCAG 2.2](https://www.w3.org/TR/WCAG22/). **Tidak ada klaim kepatuhan penuh WCAG AA**. Pemeriksaan otomatis semantics/ukuran target hanya sampel viewport awal; area scroll dan state dialog lain tidak otomatis tercakup.

| Pemeriksaan | Bukti | Status |
| --- | --- | --- |
| 320/360/390/414/430 x844 | Semua31 route pada masing-masing lebar | 155 PASS render |
| Tablet768x1024 | 31 route | 31 PASS render |
| Landscape844x390 | 31 route | 31 PASS render |
| Teks200% pada390x844 | 31 route, overflow sebelumnya7 | 31 PASS setelah fix |
| Labels, target44pt dan48dp | Login siswa, dashboard guru, Kenali Huruf, profil siswa | 12/12 guideline sampel PASS; accessibility-results.json |
| Keyboard Kenali Huruf | Existing alphabet_test pada320/390/768/1280, selection/filter/replay | PASS suite, bukan keyboard native seluruh31 route |
| Reduced motion | Existing test sound wave menghormati reduced motion | PASS komponen; semua animasi lain belum diaudit dinamis |
| Kontras utama | body11.40, muted5.17, tombol hijau6.02, biru6.64 | Memenuhi teks normal pada pasangan tersebut |
| Kontras hasil latihan | white70 di atas primary, label9/11.5 | FAIL3.84:1; QA-M01 Medium |
| Safe area/cutout/keyboard virtual | Hanya layout memakai SafeArea dan viewport logis | SKIP emulasi inset/perangkat nyata; tidak mengklaim bebas occlusion perangkat |
| Screen reader/focus order semua route | Tidak ada TalkBack/VoiceOver/NVDA dijalankan | SKIP; label guideline bukan uji screen reader |

Perbaikan F05: trailing login CTA dan aksi heading guru dibatasi Flexible hanya pada skala besar; teks progres membungkus; tombol audio memakai minimum tinggi sehingga dapat tumbuh. Tidak melakukan clamp text scale, tidak memotong teks agar test lolos, dan tidak mengganti font/komposisi referensi. Flex0 mempertahankan penempatan normal kedua CTA; tes UI terkait diulang setelah penyesuaian ini.

WCAG2.2 AA 2.5.8 memiliki target minimum24CSSpx dengan pengecualian; pemeriksaan iOS44/Android48 adalah standar ergonomi lebih ketat, bukan definisi WCAG yang sama. Label speaker, fokus dan teks alternatif di komponen memiliki tes existing. Text contrast guideline berbasis screenshot seluruh aplikasi belum dijalankan. Warna coral sampel dan angka warning pada contrast-results.json harus ditafsirkan sesuai ukuran/konteks; token sendiri bukan pelanggaran pada semua penggunaan.
