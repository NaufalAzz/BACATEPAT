# Requirements Traceability

`PASS lokal` berarti bukti baru pada skenario yang ditunjuk. `BASELINE` berarti dipertahankan dan tidak diuji ulang; tidak dihitung sebagai PASS baru. `SKIP` tidak dieksekusi. Clearance legal/izin operasional dicatat HOLD, bukan kegagalan test yang disamarkan.

| Requirement | Evidence | Status / batas |
|---|---|---|
| Freeze desain, route, stack dan business logic | [143 source hashes](freeze-before.json), [perbandingan akhir](protection.json) | PASS integritas; tidak ada source produk berubah. 31 route tiap frontend tetap. |
| Siswa login/dashboard/materi | S01/S03/S04/S08 | PASS lokal UI website dan login Flutter aktual. |
| Kenali Huruf/Sofia | S02, SHA52 pada tiga lokasi | PASS integritas/playback sampel. Pelafalan/naturalitas tidak diaudit ulang. |
| Latihan dan lanjut antarsistem | S03/X01/X02/S05 | PASS lokal; jawaban pertama bertahan, soal kedua dilanjutkan. |
| Diagnostik aktual dan progres | S06/X06, DB diagnostic900922 completed100 | PASS kontrak/scoring fixture; bukan validasi akurasi instrumen atau kemampuan siswa. |
| Rekam, replay, submit | X02/S05 | PASS pipeline MediaStream/PCM/upload browser virtual. Native/hardware SKIP L03. |
| Guru melihat siswa/progres/rekaman | A03/T01/T02/X04, SEC01 | PASS scope lokal; unauthorized teacher tidak melihat siswa/recording fixture. |
| Nilai/feedback guru kembali ke siswa | T01/X03/X04/X05/S04 | PASS kedua arah. Nilai QA dimasukkan pada form guru, disimpan/dihitung API. |
| Administrasi CRUD/validasi | A01-A07 | PASS kelas create/read/update/delete kosong QA; siswa create/edit dan unique username; protected class delete409. Tidak mengarang delete siswa yang tidak tersedia. |
| Role administrator | Backend hanya siswa/guru | Administrasi diuji sebagai guru; role admin terpisah NOT APPLICABLE. |
| Shared API/DB, bukan mock | Health marker + SELECT DATABASE guard; ID terkait dan SQL independen | PASS lokal. Redirect transport CDP ke QA8009, tidak memalsukan response. |
| Website → Flutter | X01/X03/X06/A03 | PASS bundle Flutter Web existing; bukan native device. |
| Flutter → website | X02/X04/X05/A07 | PASS scope yang sama. |
| Refresh/session/login persistence | S04/S07/S08/A03/A07 | PASS fresh load/login/navigasi yang memuat ulang data server. Server/DB service restart tidak dilakukan. |
| Session revocation / coexistence | S07/S08 | PASS revoked token401; sesi frontend lain masih dapat mengakses akun. |
| Duplicate prevention / retries | S03/X01/SEC04/SEC05 | PASS sequential resume/finish/reupload closed question; final tepat2 practice dan1 recording/attempt. Bukan parallel-load certification. |
| Konflik data | SEC03 | PASS stale evaluation409 dan identical retry tidak menambah revision. Tidak mengarang versioning untuk CRUD yang kontraknya tidak menyediakan revision. |
| Private recording, authorization | SEC01/SEC02 | PASS anonim401, siswa403, guru lain404; authorized audio private/no-store/nosniff. |
| Retensi off / production guard | Source tidak berubah; baseline hardening dan QA harness flags false | BASELINE dipertahankan; tidak menjalankan scheduler/deletion/migrasi pengguna/deploy. |
| Eight Golden Rules / Norman | [Task-based observations](UAT-SCENARIOS.md) | Internal observasi sebagian; bukan hasil peserta atau sertifikasi usability. |
| Keyboard/contrast/reduced motion | [Baseline refinement](../../web/review/refinement/ACCESSIBILITY-RESULTS.md) | BASELINE, tidak mengulang suite; manual AT/full AA SKIP L05. |
| Remaining lima SKIP baseline | [limitations.json](limitations.json), [ADB](adb-devices.log) | Lima tetap SKIP; tidak membeli hosting/provider atau memaksakan emulator. |
| UAT pengguna nyata | L06 / template manual | SKIP tambahan; tidak ada partisipan atau sign-off. |
| Sofia distribution | [Audit legal baseline](../../mobile/review/release-hardening/AUDIO-LICENSE-AUDIT.md) | HOLD voice/dataset/output; tidak menganggap lisensi model otomatis membersihkan hak output. |
| Bug handling minimal | [Bug report](BUG-REPORT.md) | 0 bug produk baru yang terbukti, 0 perubahan produk; helper QA diperbaiki berdasarkan state/transport aktual. |
| Tidak mengulang suite selesai | Tool `web/tool/system_acceptance.py` dan result30 | Tidak rerun584 assertions,75 hardening, analyzer/build mobile atau redesign/screenshot massal. |

Detail batas, blocker dan pengujian manual: [FINAL-RELEASE-CHECKLIST.md](FINAL-RELEASE-CHECKLIST.md) dan [MANUAL-TESTING-GUIDE.md](MANUAL-TESTING-GUIDE.md).
