import {escape as esc,img} from './ui.js';

const downloadIcon='<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.9" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M12 3v12m-4-4 4 4 4-4M4 17v3h16v-3"/></svg>';

function fileSize(asset){return `${(asset.sizeBytes/1048576).toLocaleString('id-ID',{maximumFractionDigits:1})} MiB`;}
function shaDetails(releases){
  return `<details class="android-download-technical"><summary>Informasi teknis</summary><div class="android-download-technical-content">${releases.map(asset=>`<section><h3>${esc(asset.abi==='arm64-v8a'?'ARM64 · Disarankan':asset.abi==='armeabi-v7a'?'ARMv7 · 32-bit':asset.abi)} · ${esc(asset.filename)}</h3><p>Versi ${esc(asset.version)} · ${esc(fileSize(asset))}</p><p>SHA-256</p><code>${esc(asset.sha256)}</code></section>`).join('')}<a href="https://github.com/NaufalAzz/BACATEPAT-Releases/releases" rel="noopener noreferrer">Lihat halaman rilis di GitHub</a></div></details>`;
}

export function androidDownloadPage(release={available:false},siteUrl='https://bacatepat.web.id/'){
  const ready=release.available===true;
  const releases=ready&&Array.isArray(release.releases)&&release.releases.length
    ?release.releases
    :ready&&release.url?[release]:[];
  const arm64=releases.find(asset=>asset.abi==='arm64-v8a');
  const armv7=releases.find(asset=>asset.abi==='armeabi-v7a');
  const primary=arm64||releases[0]||null;
  const pageUrl=new URL('/unduh/android',siteUrl).href;
  const primaryLabel=primary?.abi==='arm64-v8a'?'ARM64 · Disarankan':primary?.abi==='armeabi-v7a'?'ARMv7 · 32-bit':'Android';
  const primaryAction=ready&&primary?`<a class="android-download-action" href="${esc(primary.url)}" rel="noopener noreferrer">${downloadIcon}<span>Unduh untuk Android<small>${esc(primaryLabel)} · ${esc(fileSize(primary))}</small></span></a>`:'<p class="android-download-unavailable" role="status">Unduhan Android sedang disiapkan. Tautan akan aktif setelah rilis disetujui.</p>';
  const alternative=ready&&armv7&&primary?.abi!=='armeabi-v7a'?`<a class="android-download-alternative" href="${esc(armv7.url)}" rel="noopener noreferrer">Versi untuk perangkat 32-bit <span>${esc(fileSize(armv7))}</span></a>`:'';
  const version=ready&&primary?`Versi ${esc(primary.version)} · ${esc(fileSize(primary))}`:'Versi rilis belum tersedia';
  return `<main id="main" class="android-download-page">
    <header class="android-download-header">${img('brand-student','brand','BACATEPAT')}<div class="android-download-header-actions"><a href="#/" class="android-download-back"><span class="android-download-back-full">Kembali ke beranda</span><span class="android-download-back-short">Beranda</span><span aria-hidden="true">←</span></a><div class="theme-header-actions"></div></div></header>
    <section class="android-download-hero" aria-labelledby="android-download-title">
      <div class="android-download-copy"><p class="eyebrow">Belajar membaca, setahap demi setahap</p><h1 id="android-download-title">Belajar Membaca, Kapan Saja!</h1><p>Nikmati pengalaman belajar membaca yang interaktif dan menyenangkan langsung dari perangkat Android kamu.</p><div class="android-download-actions">${primaryAction}${alternative}</div><p class="android-download-meta">${version}</p></div>
      <div class="android-phone-stage" aria-label="Tampilan BACATEPAT pada ponsel Android"><div class="android-phone-frame"><span class="android-phone-camera" aria-hidden="true"></span><img src="/assets/android-app-screen.webp" alt="Tangkapan layar materi pembelajaran BACATEPAT di aplikasi Android" width="390" height="844" fetchpriority="high"></div><span class="android-phone-caption">Tampilan aplikasi BACATEPAT</span></div>
    </section>
    <div class="android-download-secondary">
      <section class="android-download-install" aria-labelledby="android-install-title"><p class="eyebrow">Mulai belajar</p><h2 id="android-install-title">Pasang dalam tiga langkah</h2><ol><li><span>01</span><div><strong>Unduh aplikasi</strong><p>Pilih versi Android yang sesuai dengan perangkat.</p></div></li><li><span>02</span><div><strong>Buka file APK</strong><p>Periksa bahwa file berasal dari rilis resmi BACATEPAT.</p></div></li><li><span>03</span><div><strong>Instal dan mulai belajar</strong><p>Ikuti petunjuk Android, lalu masuk dengan akun BACATEPAT.</p></div></li></ol><p class="android-download-safety">Jangan nonaktifkan Play Protect atau perlindungan perangkat. Jika Android meminta izin pemasangan, tinjau sumber file sebelum melanjutkan.</p></section>
      <aside class="android-download-aside"><section class="android-download-compat" aria-labelledby="android-compat-title"><h2 id="android-compat-title">Pilih versi yang sesuai</h2><p>ARM64 direkomendasikan untuk sebagian besar ponsel Android modern. Gunakan ARMv7 untuk perangkat 32-bit yang lebih lama. Kamu dapat memeriksa arsitektur di informasi perangkat.</p></section><a class="android-download-qr" href="${esc(pageUrl)}" aria-label="Buka halaman unduh Android BACATEPAT"><img src="/assets/android-download-qr.svg" width="112" height="112" alt="Kode QR untuk membuka halaman unduh BACATEPAT"><span>Pindai untuk membuka halaman unduh di ponsel</span></a></aside>
    </div>
    ${ready?shaDetails(releases):''}
    ${ready&&release.notes?`<section class="android-download-notes"><h2>Catatan rilis · ${esc(release.version)}</h2><p>${esc(release.notes)}</p></section>`:''}
  </main>`;
}
