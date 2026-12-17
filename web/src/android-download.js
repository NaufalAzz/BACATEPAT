import {escape as esc,img} from './ui.js';

const downloadIcon='<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.9" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M12 3v12m-4-4 4 4 4-4M4 17v3h16v-3"/></svg>';

export function androidDownloadPage(release={available:false}) {
  const ready=release.available===true;
  const releases=Array.isArray(release.releases)&&release.releases.length?release.releases:(ready&&release.url?[release]:[]);
  const actions=ready?releases.map(asset=>{
    const label=({'universal':'Semua arsitektur','arm64-v8a':'ARM 64-bit · Disarankan','armeabi-v7a':'ARM 32-bit · Alternatif',x86_64:'x86 64-bit'})[asset.abi]||asset.abi;
    const size=`${(asset.sizeBytes/1048576).toLocaleString('id-ID',{maximumFractionDigits:1})} MiB`;
    return `<a class="android-download-action" href="${esc(asset.url)}" rel="noopener noreferrer" aria-label="Unduh ${esc(asset.filename)} (${esc(label)}) dari GitHub Releases">${downloadIcon}<span>Unduh Android · ${esc(label)} <small>${esc(size)}</small></span></a>`;
  }).join(''):'<div class="android-download-unavailable" role="status">Aplikasi segera tersedia</div>';
  const meta=ready?`Versi ${esc(release.version)} · ${releases.length} pilihan APK`:'Unduhan publik sedang disiapkan. Silakan gunakan website sementara ini.';
  return `<main id="main" class="android-download-page">
    <header class="android-download-header">${img('brand-student','brand','BACATEPAT')}<div class="android-download-header-actions"><a href="#/" class="android-download-back"><span class="android-download-back-full">Kembali ke beranda</span><span class="android-download-back-short">Beranda</span><span aria-hidden="true">→</span></a><div class="theme-header-actions"></div></div></header>
    <section class="android-download-hero" aria-labelledby="android-download-title">
      <div class="android-download-copy"><p class="eyebrow">Belajar di mana pun</p><h1 id="android-download-title">BACATEPAT di Android</h1><p>Belajar membaca bersama BACATEPAT melalui ponsel Android. Masuk dengan akun yang diberikan sekolah untuk mengakses kegiatan belajar.</p><div class="android-download-actions">${actions}</div><p class="android-download-meta">${meta}</p></div>
      <div class="android-download-art" aria-hidden="true"><img src="/assets/images/reference/welcome-books.png" alt="" loading="eager"></div>
    </section>
    <div class="android-download-info"><section aria-labelledby="android-install-title"><h2 id="android-install-title">Cara memasang</h2><ol><li>Unduh APK dari tautan rilis resmi setelah tersedia.</li><li>Buka file yang diunduh di ponsel Android.</li><li>Jika Android meminta izin, izinkan pemasangan dari sumber tersebut untuk proses ini.</li><li>Pasang aplikasi, lalu masuk menggunakan akun BACATEPAT.</li></ol></section><section aria-labelledby="android-safety-title"><h2 id="android-safety-title">Keamanan unduhan</h2><p>${ready?'Tautan menuju GitHub Releases. Cocokkan SHA-256 setelah mengunduh sebelum memasang.':'Tautan unduh akan ditampilkan setelah APK rilis ditandatangani dan diperiksa.'}</p>${ready?releases.map(asset=>`<div class="android-download-checksum"><span>SHA-256 · ${esc(asset.filename)}</span><code>${esc(asset.sha256)}</code></div>`).join(''):''}<p class="android-download-compat">${ready?`Memerlukan Android 7.0 atau lebih baru; APK sesuai arsitektur perangkat. Uji perangkat fisik tetap diperlukan.`:'Kompatibilitas perangkat akan dikonfirmasi setelah pengujian APK rilis.'}</p></section></div>
    ${ready&&release.notes?`<section class="android-download-notes"><h2>Catatan rilis</h2><p>${esc(release.notes)}</p></section>`:''}
  </main>`;
}
