function alternativeDecision(section, review, entry) {
  const key = `${review.provider}-${review.voice}-${entry.id}`;
  const name = document.createElement('input');
  name.placeholder = 'Nama peninjau';
  name.setAttribute('aria-label', `Peninjau ${entry.label}`);
  section.append(name);
  const checks = review.criteria || ['Pelafalan Indonesia benar dan diucapkan sekali',
    'Tidak ada aksen Inggris atau bunyi tambahan', 'Jernih, natural, tanpa pecah atau bunyi robotik'];
  const boxes = checks.map(text => {
    const label = document.createElement('label'), box = document.createElement('input');
    label.style.cssText = 'display:flex;align-items:center;gap:12px;min-height:44px';
    box.type = 'checkbox';
    box.style.cssText = 'min-height:24px;width:24px;flex:none';
    label.append(box, document.createTextNode(text));
    section.append(label);
    return box;
  });
  const decision = document.createElement('select');
  decision.setAttribute('aria-label', `Penilaian alternatif ${entry.label}`);
  for (const [value, text] of [['pending', 'Belum diputuskan'], ['rejected', 'Tolak sampel'],
    ['approved', 'Setujui setelah mendengarkan']]) decision.add(new Option(text, value));
  const note = document.createElement('input');
  note.className = 'note';
  note.placeholder = 'Catatan pendengaran / perangkat';
  note.setAttribute('aria-label', `Catatan alternatif ${entry.label}`);
  const saved = results[key];
  if (saved?.sha256 === entry.quality.sha256) {
    name.value = saved.reviewer || '';
    note.value = saved.note || '';
    decision.value = saved.decision || 'pending';
    boxes.forEach((box, i) => box.checked = saved.checks?.[i]?.accepted === true);
  }
  const submit = document.createElement('button');
  submit.textContent = 'Simpan penilaian';
  submit.onclick = () => {
    if (decision.value === 'approved' && (!name.value.trim() || boxes.some(box => !box.checked))) {
      state('error', 'Isi nama peninjau dan konfirmasi seluruh kriteria setelah mendengarkan.');
      return;
    }
    results[key] = {provider: review.provider, voice: review.voice, id: entry.id,
      decision: decision.value, reviewer: name.value.trim(), note: note.value,
      checks: boxes.map((box, i) => ({criterion: checks[i], accepted: box.checked})),
      path: entry.path, sha256: entry.quality.sha256, reviewedAt: new Date().toISOString()};
    save();
    state('idle');
  };
  const row = document.createElement('div');
  row.className = 'row';
  row.append(decision, note, submit);
  section.append(row);
}

async function loadAlternative() {
  const host = document.querySelector('#alternative');
  try {
    const folder = new URLSearchParams(location.search).get('source') === 'human' ? 'human-audio' : 'alternative-audio';
    const review = await fetchJSON(`/review/${folder}/latest.json`);
    host.replaceChildren();
    const heading = document.createElement('h2'), info = document.createElement('p');
    heading.textContent = `${review.provider} · ${review.voice} · bahasa Indonesia`;
    info.textContent = `Status: ${review.status}. Suara perempuan, prosodi default, tanpa perubahan pitch/tempo atau filter. Produksi belum diganti. Persetujuan hanya menyimpan penilaian, tidak memasang aset.`;
    host.append(heading, info);
    if (review.error) {
      const error = document.createElement('p');
      error.textContent = `Generasi dihentikan: ${review.error.type}: ${review.error.message}`;
      host.append(error);
    }
    for (const entry of review.samples) {
      revisions.set(entry.path, entry.quality.sha256);
      revisions.set(entry.wavPath, entry.wavSha256);
      const section = document.createElement('section'), title = document.createElement('h3');
      section.className = 'clip';
      section.dataset.alternative = entry.id;
      title.textContent = `${entry.label} · input ${entry.input}`;
      section.append(title);
      group(section, 'MP3 alternatif', entry.path);
      group(section, 'WAV sumber', entry.wavPath);
      const old = review.productionSnapshot.clips[entry.id];
      const backupPath = entry.path.slice(0, entry.path.lastIndexOf('/')) + '/backup/' + entry.id + '.mp3';
      revisions.set(backupPath, old.sha256);
      group(section, 'Aset lama', backupPath);
      alternativeDecision(section, review, entry);
      host.append(section);
    }
    window.alternativeReviewReady = review.samples.length;
  } catch (error) {
    host.textContent = `Sampel alternatif belum dapat dimuat: ${error.message}. Aset produksi tidak berubah.`;
  }
}
loadAlternative();
