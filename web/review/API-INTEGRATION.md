# Shared API

Tidak ada perubahan source Laravel, skema, atau database pengguna. `web/tool/server.mjs` hanya static server/proxy development; business logic seluruhnya tetap `api`. Production dapat memakai API HTTPS existing secara langsung. `tool/qa_router.php` adalah bootstrap **khusus QA**, bukan backend baru: memanggil aplikasi Laravel yang sama, memaksa DB QA/port 3308, cache terisolasi, CORS localhost QA, AI kosong dan retensi nonaktif.

| Modul | Endpoint existing yang dipakai |
|---|---|
| Session | `POST auth/login`, `GET auth/me`, `GET auth/learning-data`, `POST auth/logout`, `PUT auth/password` |
| Siswa/kelas | `guru/siswa`, `guru/siswa/{id}`, `guru/kelas`, `guru/kelas/{id}`, reset-password/status/persetujuan/rekomendasi/pendampingan siswa |
| Konten | `guru/materi`, `guru/materi/{id}`, status materi, `guru/soal`, `guru/soal/{id}`, review soal |
| Diagnostik guru | `guru/diagnostik`, detail, status dan hasil tes |
| AI existing | `POST guru/ai/{materi,soal}`, `GET guru/ai/permintaan/{id}`; 503 dijelaskan bila provider belum dikonfigurasi |
| Belajar siswa | `siswa/diagnostik/aktif`, mulai/jawaban/selesai/hasil; `siswa/latihan/mulai`, jawaban/selesai/riwayat; snapshot `siswa/{kind}/hasil/{id}/soal` |
| Rekaman | `POST siswa/rekaman` multipart `file`, `soal_id`, tepat satu hasil latihan/diagnostik; guru list/detail/audio/hapus/evaluasi dan revisi evaluasi |
| Hasil | `siswa/perkembangan`, `siswa/evaluasi`, perkembangan siswa/kelas guru, riwayat siswa, `guru/laporan/{scope}/{id}` PDF dengan filter tanggal |
| Profil | `PUT guru/profil`, session profile; preferensi visual hanya sessionStorage |

Semua endpoint relatif terhadap `/api/v1`. Siswa tidak menerima kunci jawaban. Skor, placement, penyelesaian dan authorization berasal dari server. Agregat tampilan grafik hanya merangkum skor/timestamp respons; durasi sesi dijelaskan sebagai waktu elapsed, bukan waktu aktif belajar.

Pencarian siswa lintas halaman mengirim `q`/`kelas_id` ke server, filter materi memakai `aspek`. Filter soal menggunakan DTO scoped lengkap dari `auth/learning-data`, lalu paginasi tampilan; tidak menyimpan perubahan data lokal. Beranda siswa mendahulukan rekomendasi aktif server, lalu materi aktif lainnya sebagai pilihan tambahan.

Bearer disimpan sessionStorage, dibersihkan pada logout/401; tab baru memerlukan session-nya sendiri. Logout offline tetap membersihkan session/layar privat lokal dan menyatakan pencabutan server belum berhasil, bukan mengklaim token remote dicabut. Tetap dapat dibaca JavaScript same-origin: CSP dan escaping mengurangi risiko XSS, bukan menjadikannya HttpOnly. Request memiliki timeout 30 detik, validasi/error server ditampilkan dan retry eksplisit. Request privat lama dibatalkan ketika audio diganti/halaman ditinggalkan. Revisi evaluasi membawa nomor revision untuk guard konflik existing.

52 MP3 lokal menggunakan SHA sebagai query fingerprint; sumber/code bundle juga berfingerprint. Tidak ada TTS/fallback voice/external audio request. Audio siswa tetap melalui bearer-fetch private stream, blob URL dibersihkan; header **private, no-store** dipertahankan proxy.

Mic: interaksi + consent eksplisit, WAV PCM mono 16kHz, 1–59 detik, replay sebelum upload; konversi sample rate hanya rekaman pengguna bila hardware berbeda. Tidak memproses ulang MP3 Sofia. Track/context/blob dibersihkan saat cancel/route/pagehide; permission error dan late permission ditangani. File privat disimpan oleh backend existing dengan consent dan FFprobe, bukan folder publik website.
