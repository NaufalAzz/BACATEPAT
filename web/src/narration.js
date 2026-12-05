import {escape as esc, speaker} from './ui.js';

export function narrationControl(id, label = 'Dengarkan bacaan') {
  return `<div data-narration="${esc(id)}"><button class="btn" type="button" data-narration-play>${speaker} ${esc(label)}</button><button class="btn" type="button" data-narration-replay hidden>Ulangi</button><p role="status" aria-live="polite" data-narration-status></p></div>`;
}

export function bindNarration(root, ctx, references) {
  const epoch = ctx.epoch();
  for (const [id, path] of Object.entries(references)) {
    const box = root.querySelector(`[data-narration="${id}"]`);
    if (!box) continue;
    const play = box.querySelector('[data-narration-play]'), replay = box.querySelector('[data-narration-replay]'), status = box.querySelector('[data-narration-status]');
    let serial = 0, busy = false;
    const valid = ticket => ticket === serial && box.isConnected && ctx.isCurrent(epoch);
    const show = () => {
      if (!box.isConnected || !ctx.isCurrent(epoch)) { serial++; ctx.audio.removeEventListener('change', show); return; }
      const own = ctx.audio.key === path;
      play.textContent = own && ctx.audio.state === 'playing' ? 'Jeda bacaan' : own && ctx.audio.state === 'paused' ? 'Lanjutkan bacaan' : 'Dengarkan bacaan';
      replay.hidden = !(own && ['playing', 'paused', 'replay'].includes(ctx.audio.state));
      if (own) status.textContent = ({loading:'Memuat audio…', playing:'Sedang dibacakan.', paused:'Audio dijeda.', replay:'Bacaan selesai.', error:ctx.audio.error})[ctx.audio.state] || '';
      if (busy && ctx.audio.key !== path) serial++;
    };
    ctx.audio.addEventListener('change', show);
    async function start(restart = false) {
      if (busy) return;
      if (['recording', 'loading'].includes(ctx.mic?.state)) { status.textContent = 'Hentikan perekaman sebelum mendengarkan bacaan.'; return; }
      if (!restart && ctx.audio.key === path && ctx.audio.player && ctx.audio.state === 'playing') { ctx.audio.player.pause(); ctx.audio.update('paused'); return; }
      if (!restart && ctx.audio.key === path && ctx.audio.player && ctx.audio.state === 'paused') {
        const player=ctx.audio.player, ticket=ctx.audio.serial;
        try { await player.play(); if(ctx.audio.player===player && ctx.audio.serial===ticket && ctx.isCurrent(epoch))ctx.audio.update('playing'); } catch { if(ctx.audio.serial===ticket)ctx.audio.update('error', 'Audio tidak dapat dilanjutkan. Tekan ulangi.'); } return;
      }
      ctx.audio.stop(); ctx.audio.key = path;
      const ticket = ++serial, audioTicket = ctx.audio.serial;
      busy = true; play.disabled = true; status.textContent = 'Memuat audio…';
      try {
        const {data} = await ctx.api.get(path);
        if (!valid(ticket) || ctx.audio.serial !== audioTicket) return;
        if (data.status !== 'ready') {
          status.textContent = data.status === 'pending' ? 'Audio sedang antre. Kamu tetap bisa belajar; periksa kembali nanti.' : data.status === 'error' ? 'Audio gagal disiapkan. Guru dapat meminta pembuatan ulang.' : 'Audio belum tersedia. Kamu tetap bisa membaca teks.';
          return;
        }
        const separator = path.includes('?') ? '&' : '?';
        const blob = await ctx.api.get(`${path}${separator}file=1&version=${encodeURIComponent(data.version)}`, {blob:true});
        if (!valid(ticket) || ctx.audio.serial !== audioTicket) return;
        const url = URL.createObjectURL(blob);
        busy = false;
        const playing = ctx.audio.play(url, path); ctx.audio.url = url;
        await playing;
      } catch (error) { if (valid(ticket)) status.textContent = error.message || 'Audio belum dapat dimuat. Coba lagi.'; }
      finally { busy = false; if (box.isConnected) play.disabled = false; }
    }
    play.onclick = () => start(); replay.onclick = () => start(true);
  }
}
