async function loadLetterRevisions() {
  const host = document.createElement('section');
  host.id = 'revisions';
  document.querySelector('#endings').before(host);
  try {
    const review = await fetchJSON('/review/letter-endings/revisions-latest.json');
    const heading = document.createElement('h2'), info = document.createElement('p');
    heading.textContent = 'Revisi C / E / M / X / Y';
    info.textContent = review.productionInstalled
      ? '26 huruf sudah disetujui dan aktif. Pilihan akhir: C1/M2/X2/Y1 dari Kandidat WAV; E1 dari WAV mentah model. MP3 produksi dibuat dari sumber pilihan tersebut. E hanya diselaraskan volumenya; tidak ada regenerasi, trimming atau pengubahan pitch/tempo.'
      : '21 huruf sudah disetujui dan aktif. Lima huruf berikut tetap memakai aset produksi lama sampai Anda menyetujui kandidat tertentu. Bandingkan MP3 dan WAV; hasil tes teknis bukan validasi pelafalan.';
    host.append(heading, info);
    if (review.error) {
      const error = document.createElement('p');
      error.textContent = `Generasi dihentikan: ${review.error.type}: ${review.error.message}`;
      host.append(error);
    }
    for (const letter of ['c', 'e', 'm', 'x', 'y']) {
      const title = document.createElement('h3');
      title.textContent = letter.toUpperCase();
      host.append(title);
      for (const entry of review.samples.filter(sample => sample.letterId === letter)) {
        const section = document.createElement('section'), label = document.createElement('h4');
        section.className = 'clip';
        section.dataset.revision = entry.id;
        label.textContent = `${entry.id} · ${JSON.stringify(entry.input)} · ${entry.style}`;
        const target = document.createElement('p');
        target.textContent = entry.target;
        section.append(label, target);
        if (entry.installedPath) {
          const installed = document.createElement('p');
          installed.textContent = 'Disetujui melalui pendengaran pengguna dan terpasang · sumber ' + entry.approval.sourceFormat;
          section.append(installed);
          for (const [name, path, hash] of [
            ['Produksi final MP3', entry.installedPath, entry.installedSha256],
            ['Produksi final WAV', entry.productionWavPath, entry.productionWavSha256]
          ]) {
            revisions.set(path, hash);
            group(section, name, path);
          }
        }
        if (entry.error) {
          const error = document.createElement('p');
          error.textContent = 'Tidak menjadi kandidat: ' + entry.error;
          section.append(error);
        }
        for (const [name, path, hash] of [
          ['Produksi saat ini', entry.beforePath, entry.beforeSha256],
          ['Kandidat MP3', entry.path, entry.quality?.sha256],
          ['Kandidat WAV', entry.wavPath, entry.wavSha256],
          ['WAV mentah model', entry.rawPath, entry.rawSha256]
        ]) {
          if (!path || !hash) continue;
          revisions.set(path, hash);
          group(section, name, path);
        }
        if (entry.plotPath) {
          const image = document.createElement('img');
          image.src = '/' + entry.plotPath;
          image.alt = `Waveform dan spectrogram produksi serta kandidat ${entry.id}`;
          image.loading = 'lazy';
          image.style.cssText = 'display:block;max-width:100%;height:auto';
          section.append(image);
        }
        if (entry.path) {
          const metrics = document.createElement('p');
          metrics.textContent = `${entry.quality.seconds.toFixed(2)} detik · RMS aktif ${entry.quality.activeRmsDbfs.toFixed(1)} dBFS · clipping ${entry.quality.clippedSamples} · tanpa trimming/pengubahan pitch/tempo. ${entry.installedPath ? 'Sumber pilihan sudah dipasang.' : 'Varian ini tidak dipasang.'}`;
          section.append(metrics);
          if (!review.productionInstalled) alternativeDecision(section, review, entry);
        }
        host.append(section);
      }
    }
    window.letterRevisionReviewReady = review.samples.filter(entry => entry.path).length;
  } catch (error) {
    host.textContent = 'Revisi lima huruf belum tersedia: ' + error.message;
  }
}
loadLetterRevisions();
