async function loadLetterEndings() {
  const host = document.querySelector('#endings');
  try {
    const review = await fetchJSON('/review/letter-endings/latest.json');
    host.replaceChildren();
    const heading = document.createElement('h2'), info = document.createElement('p');
    heading.textContent = review.scope === 'all-26' ? 'Akhir pelafalan · A–Z' : 'Akhir pelafalan · A/B/H/K/W';
    info.textContent = review.scope === 'all-26'
      ? `${review.installedLetterIds.length} huruf disetujui dan terpasang; ${26 - review.installedLetterIds.length} menunggu review. Bandingkan setiap huruf sebelum menyetujui. Audio contoh kata tetap utuh.`
      : 'Kandidat belum dipasang. Bandingkan WAV mentah, MP3 sebelum/sesudah, serta waveform dan spectrogram. Tidak ada trimming yang dipaksakan pada vokal. Ukuran ekor akustik tidak membuktikan bunyi h sudah hilang.';
    host.append(heading, info);
    const gallery = document.createElement('a');
    gallery.href = '/review/letter-endings/waveforms.html';
    gallery.textContent = 'Lihat waveform dan spectrogram seluruh 26 huruf';
    host.append(gallery);
    const pending = new Set(['c', 'e', 'm', 'x', 'y']);
    const entries = [...review.samples].sort((a, b) => Number(pending.has(b.id)) - Number(pending.has(a.id)));
    for (const entry of entries) {
      const section = document.createElement('section'), title = document.createElement('h3');
      section.className = 'clip';
      section.dataset.ending = entry.id;
      title.textContent = `${entry.label} · ${entry.style === 'default' ? 'tanpa titik akhir' : 'instruksi artikulasi clear and informative'}`;
      section.append(title);
      if (review.scope === 'all-26') {
        const status = document.createElement('p');
        const installed = review.installedLetterIds.includes(entry.id);
        status.textContent = installed ? 'Disetujui pengguna · terpasang di produksi' : 'Kandidat sebelumnya ditolak pengguna · lihat revisi di bagian paling atas';
        section.dataset.approval = installed ? 'installed' : 'pending';
        section.append(status);
      }
      for (const [label, path, hash] of [
        ['Sebelum MP3', entry.beforePath, entry.beforeSha256],
        ['Sebelum WAV mentah', entry.beforeRawPath, entry.beforeRawSha256],
        ['Kandidat MP3', entry.path, entry.quality.sha256],
        ['Kandidat WAV', entry.wavPath, entry.wavSha256],
        ['Kandidat WAV mentah', entry.rawPath, entry.rawSha256]
      ]) {
        revisions.set(path, hash);
        group(section, label, path);
      }
      const note = document.createElement('p');
      note.textContent = `Input ${JSON.stringify(entry.originalInput)} → ${JSON.stringify(entry.input)}. Bagian tidak periodik terukur ${Math.round(entry.beforeAnalysis.unvoicedTailSeconds * 1000)} → ${Math.round(entry.afterAnalysis.unvoicedTailSeconds * 1000)} ms. Ini bisa meliputi pelepasan vokal yang sah. Pitch/tempo tidak diproses; dampak sintesis pada karakter suara tetap perlu didengarkan.`;
      section.append(note);
      if (entry.reviewFlags?.length) {
        const caution = document.createElement('p');
        caution.textContent = 'Bagian akhir tidak periodik lebih panjang daripada sebelumnya. Dengarkan khusus; jangan menyimpulkan kandidat lebih baik dari metrik saja.';
        section.append(caution);
      }
      if (entry.plotPath) {
        const image = document.createElement('img');
        image.src = '/' + entry.plotPath;
        image.alt = `Waveform dan spectrogram ${entry.label} sebelum dan kandidat. Garis putus-putus adalah akhir periodisitas tinggi, bukan petunjuk potong.`;
        image.loading = 'lazy';
        image.style.cssText = 'display:block;max-width:100%;height:auto';
        section.append(image);
      }
      if (!review.installedLetterIds?.includes(entry.id) && entry.approval?.decision !== 'rejected') alternativeDecision(section, review, entry);
      host.append(section);
    }
    window.letterEndingReviewReady = review.samples.length;
  } catch (error) {
    host.textContent = 'Perbandingan akhir huruf belum tersedia: ' + error.message;
  }
}
loadLetterEndings();
