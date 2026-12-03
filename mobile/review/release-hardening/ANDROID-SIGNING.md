# Android signing dan application identity

## Audit aktual

[aapt pada APK debug QA](android-identity.log): application ID/namespace existing `com.example.mobile`, versionName 1.0.0, versionCode 1, min SDK 24, target/compile SDK 36, label BacaTepat, activity com.example.mobile.MainActivity. Permission INTERNET, RECORD_AUDIO dan generated DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION. Logo/icon BACATEPAT custom dan splash existing dipertahankan. Tidak ada identitas permanen baru.

Android allowBackup=false ditambahkan untuk mengurangi penyalinan session/data privat melalui Auto Backup; manifest APK debug membuktikan nilai false. Tidak mengklaim semua OEM/data transfer atau iOS sudah divalidasi. API/routing/font/layout dan aset tidak berubah.

**Usulan, memerlukan persetujuan:** `id.bacatepat.mobile`. Pemilik harus memverifikasi identitas organisasi, ketersediaan ID di store dan keputusan kepemilikan sebelum menetapkannya. Prefix ini bukan klaim bahwa domain bacatepat.id dimiliki proyek. Jika ada domain/ID resmi existing, gunakan yang benar-benar dimiliki/disetujui.

Gradle menerima BACATEPAT_APPLICATION_ID melalui project property atau environment. Namespace/source package tetap existing agar class/channel native tidak diganti tanpa kebutuhan. Setelah ID berubah, aplikasi diperlakukan sebagai paket/penyimpanan OS berbeda; tidak otomatis mewarisi instalasi/data/session paket lama. Routing dan URL API tidak memakai ID tersebut. Sebelum first release, pastikan ID, cert dan versionCode; untuk update jangan mengubah package/signature sembarangan. Riwayat Play Store belum tersedia.

## Signing privat

Tidak ada key dibuat. Debug signing tidak dipakai release. Konfigurasi dapat berasal dari:

| key.properties | Environment alternatif |
| --- | --- |
| storeFile | BACATEPAT_KEYSTORE_FILE |
| storePassword | BACATEPAT_KEYSTORE_PASSWORD |
| keyAlias | BACATEPAT_KEY_ALIAS |
| keyPassword | BACATEPAT_KEY_PASSWORD |

Environment nonblank mengoverride field file. Path absolut dianjurkan; path relatif dihitung dari `mobile/android`. Gunakan satu sumber kredensial yang konsisten agar alias/password tidak tercampur. `android/key.properties.example` berisi nama field kosong. key.properties, *.jks, *.keystore, *.p12 dan *.pfx diabaikan Git; simpan keystore di luar repo/webroot dengan ACL terbatas, backup terenkripsi dan prosedur pemulihan pemilik.

Guard release mensyaratkan seluruh field, file key existing, alias bukan androiddebugkey, approved ID bukan com.example.*, API HTTPS live `/api/v1` dan demo false. [Build tanpa key](signing-guard.log) ditolak dengan jelas; tidak ada APK/AAB distribusi dibuat. Kredensial env tidak diteruskan sebagai argumen CLI atau dicetak. Jangan memakai verbose/debug logging yang dapat menampilkan environment pada CI. Pengujian positive signing/cert memerlukan key milik pemilik; tidak memakai key palsu untuk meluluskan gate.

## Pembuatan key: pemilik saja setelah menyetujui

Untuk aplikasi yang sudah pernah didistribusikan, gunakan keystore existing/Play App Signing yang benar. Jangan membuat pengganti tanpa rencana rotasi resmi. Untuk aplikasi baru, pemilik dapat menjalankan perintah berikut secara manual, mengganti path dan alias; password/identitas diminta interaktif:

```powershell
keytool -genkeypair -v -keystore C:/LOKASI-PRIVAT/bacatepat-upload.jks -storetype JKS -keyalg RSA -keysize 2048 -validity 10000 -alias ALIAS_PEMILIK
```

Perintah tidak dijalankan agent. Ikuti [panduan signing Flutter resmi](https://docs.flutter.dev/deployment/android#sign-the-app) dan skema upload/app-signing key store yang dipilih pemilik. Jangan menaruh password literal dalam shell history. CI sebaiknya inject empat env di atas melalui secret manager; hapus dari sesi setelah build. File properties privat juga sah bila ACL aman dan tidak masuk Git.

## Build APK dan AAB setelah semua setting tersedia

```powershell
cd mobile
# Nilai berikut harus diputuskan/disetujui pemilik; bukan ID yang sudah ditetapkan.
$env:BACATEPAT_APPLICATION_ID = 'ID_RESMI_DISETUJUI'
powershell -File tool/build_release.ps1 -Target apk -Config config/production.local.json
powershell -File tool/build_release.ps1 -Target appbundle -Config config/production.local.json
```

Gunakan parameter -BuildName/-BuildNumber sesuai riwayat rilis; versionCode harus meningkat. APK berada di build/app/outputs/flutter-apk/app-release.apk dan AAB di build/app/outputs/bundle/release/app-release.aab **hanya setelah build benar-benar sukses**. Path ini instruksi, bukan artefak yang dibuat tugas ini.

Sesudah build, `apksigner verify --print-certs <APK>` harus sukses dan fingerprint cocok dengan catatan pemilik; `jarsigner -verify <AAB>` memeriksa signature JAR AAB. Jangan hanya mempercayai nama alias. Instal/uji pada perangkat, termasuk upgrade dari versi sebelumnya. APK debug existing menunjuk server QA emulator dan bukan artefak distribusi. Positive release signing, instalasi dan store upload tetap BLOCKED/SKIP sampai key/hosting/perangkat tersedia.
