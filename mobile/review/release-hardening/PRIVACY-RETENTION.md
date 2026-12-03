# Recording retention & privacy

## Konfigurasi: proposal, belum diaktifkan

| Variable | Default | Arti |
| --- | --- | --- |
| RECORDING_RETENTION_APPROVED | false | Hanya true setelah pemilik menyetujui kebijakan. |
| RECORDING_RETENTION_DELETE_ENABLED | false | Izin operasional cleanup; bukan pengganti approval. |
| RECORDING_RETENTION_NOTIFY_ENABLED | false | Izin pengiriman pemberitahuan nyata. |
| RECORDING_PENDING_DAYS | 30 | Usulan hari kalender sejak submit untuk file belum dinilai. |
| RECORDING_REVIEWED_MODE | teacher | Pertahankan preferensi guru existing 1–180 hari; default DB 90. |
| RECORDING_REVIEWED_DAYS | 30 | Dipakai hanya jika mode fixed disetujui, untuk evaluasi berikutnya. |
| RECORDING_NOTICE_DAYS | 7 | Window pemberitahuan sekaligus minimum grace setelah notice. |

Durasi harus integer positif maksimal 3650; mode hanya teacher/fixed. Kalender mengikuti timezone server existing (UTC). Deadline yang sudah tersimpan dipertahankan; perubahan config tidak diam-diam menulis ulang seluruh deadline existing. Ketika guru pertama kali mengevaluasi, deadline pending diganti dengan kebijakan reviewed dan notice pending direset. Revisi nilai tidak otomatis memperpanjang masa simpan.

## Lifecycle

1. Capture mobile/web: PCM mono 16 kHz dalam memori, maksimal 60 detik. Cancel/dispose membersihkan buffer, stop capture/player dan file replay sementara yang dilaporkan plugin. Tidak menambahkan persistent recording store atau telemetry suara.
2. Native playback dapat menggunakan cache privat plugin. Cleanup normal sudah ada; crash/force-kill, OS backup/data transfer dan penghapusan cache pada perangkat belum diuji. Android allowBackup=false ditambahkan dan diverifikasi dalam APK debug; ini bukan jaminan semua OEM/data transfer mematuhinya. iOS backup/cache tetap perlu pemeriksaan perangkat.
3. Upload: consent wali saat ini dan snapshot, attempt/soal milik siswa, MIME/extension/ukuran/durasi FFprobe. File disimpan lokal server di `storage/app/private/recordings`, bukan public URL. Transaksi gagal membersihkan upload orphan melalui handler existing.
4. Metadata DB tetap mereferensikan attempt dan hasil. Tenggat upload baru hanya disimpan bila policy approved. Legacy pending tanpa tenggat dihitung dari submitted_at; reviewed tanpa tenggat dihitung dari evaluated_at dan kebijakan terkait. Tidak merekayasa nilai atau menyelesaikan latihan yang belum dinilai.
5. Scheduler harian existing memakai service terpusat. Default `rekaman:retensi` adalah dry-run: tidak menulis notice, mengirim email, atau menghapus file. Preview menghasilkan recording ID, fase, tanggal dan action; tanpa nama siswa, path privat, email atau isi suara.
6. Pemberitahuan email dikirim ke guru pemilik attempt/historical class, dengan ID rekaman dan tanggal saja. Tidak ada lampiran/link publik/nama atau teks ucapan anak. Memerlukan approval, notify enabled dan transport delivery smtp/ses/postmark/resend; log/array/failover tidak dianggap delivery production. Email gagal/null tidak menandai sukses. SMTP dibatasi timeout 15 detik. Acceptance transport bukan bukti pesan dibaca/masuk inbox.
7. Penghapusan otomatis hanya jika deadline lewat, notice cocok dengan deadline, dan masa tenggang penuh terlewati. Jumlah hari yang dijanjikan email disimpan sebagai receipt; menurunkan config tidak boleh mempersingkat janji yang sudah dikirim. Grace memakai nilai terbesar antara config sekarang dan receipt. Notice pertama membekukan deadline legacy yang sebelumnya kosong. Receipt lama tanpa periode terverifikasi harus diberitahukan ulang. Email guru kosong/transport gagal atau notice stale memblokir deletion. Perubahan deadline memerlukan notice baru. Grace dapat menunda purge melewati deadline, termasuk preferensi reviewed yang lebih pendek; pemilik harus menyetujui perilaku ini.
8. Cleanup mengunci dan memeriksa ulang row, menolak path di luar `recordings/<filename>`, menghapus file, lalu menulis private_storage_path=null, status=file_deleted dan file_deleted_at. File yang sudah hilang dapat difinalisasi idempoten. Retry diperlukan bila FS/DB gagal; DB dan filesystem bukan satu transaksi atomik, tetapi retry menangani file hilang sebelum metadata final.
9. Nilai, revisi guru, mastery/progres, attempt dan riwayat tidak dihapus. API evaluasi dan DTO mobile tetap memuat nilai setelah file hilang; diuji pada endpoint sebenarnya. Retensi file **bukan** penghapusan seluruh data pribadi: transkrip AI, target text, metadata, nilai, audit, serta backup membutuhkan kebijakan terpisah.

## Dry-run dan aktivasi setelah persetujuan

Dari `api`, setelah konfigurasi/schema benar:

```powershell
php artisan rekaman:retensi --dry-run
```

Flag --dry-run tidak boleh digabung --execute/--notify. Tanpa flags juga preview. --execute ditolak jika approval atau delete_enabled false. --notify ditolak jika approval/notify_enabled false atau transport tidak memenuhi syarat. Scheduler hanya menambahkan flags yang aktif pada konfigurasi, dan memakai withoutOverlapping.

Urutan yang disarankan untuk **pemilik setelah menyetujui**:

1. Tetapkan kebijakan tertulis; backup DB dan storage secara privat; migrasi schema setelah izin. Jalankan dry-run, periksa calon expiry dan jumlah file.
2. Konfigurasikan delivery email nyata, approved=true, notify_enabled=true, delete_enabled=false; refresh config cache/restart proses. Uji delivery pada alamat staging milik pemilik, termasuk kegagalan dan missing-email. Agent tidak mengirim email nyata.
3. Jalankan --notify; monitor handoff dan delivery. Tunggu masa tenggang; tinjau dry-run lagi. Jangan mengganti mailer menjadi log untuk melewati perlindungan.
4. Setelah approval penghapusan aktual, aktifkan delete_enabled dan --execute; scheduler selanjutnya mengikuti config. Pantau JSON hasil/exit code dan kegagalan cron. Mengubah flags tanpa memperbarui config cache tidak mengubah scheduler yang sudah membaca konfigurasi lama.

Penghapusan manual melalui API guru existing tetap memerlukan autentikasi dan scope ownership; tidak dijalankan pada data pengguna dalam tugas ini. Consent dicabut menolak streaming; tidak otomatis menghapus nilai atau memicu email/AI. AI existing memerlukan consent AI dan konfigurasi provider.

## Migrasi dan bukti

`2026_12_03_000002_add_recording_retention_notice.php` hanya menambah nullable retention_notified_at, retention_notice_for dan retention_notice_days. Diterapkan pada dua DB QA port 3308, bukan DB pengguna. Down/up clone mempertahankan seluruh kolom recording existing. Down menghilangkan receipt notice; rollback harus bersama versi backend kompatibel. Setelah reapply, notice/grace baru diperlukan; jangan mengisi receipt palsu agar deletion dapat berjalan.

[59 kasus](tests.log) mencakup dry-run DB/file tidak berubah, approval, pengiriman in-memory, dedup, warning sebelum expiry, grace overdue, future expiry, kegagalan mail, missing email/file, traversal, upload FFprobe, authorization/consent, evaluasi dan nilai setelah deletion. File valid WAV pada Storage::fake, mail ArrayTransport, DB transaction rollback. Dua regression suite dan dua pemeriksaan migrasi juga lulus. SMTP production, race/load multi-proses dan perangkat fisik belum divalidasi.

## Keputusan privasi tersisa

Pemilik perlu menyetujui masa simpan metadata/transkrip/backup, legal basis/consent dan pemberitahuan untuk data anak, proses permintaan penghapusan, serta alur latihan pending yang audio-nya expired. Cleanup mempertahankan attempt pending tanpa membuat skor palsu atau mengubahnya menjadi completed; pemilik harus menentukan re-record/ulang latihan yang sesuai. Jangan mengaktifkan deletion sebelum alur ini dan delivery notice ditinjau. Default tetap non-destruktif.
