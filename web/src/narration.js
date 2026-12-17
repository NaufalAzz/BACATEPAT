import {escape as esc, speaker} from './ui.js';

const autoReadableTypes=new Set(['multiple_choice','short_answer','essay','audio_comprehension','word_arrangement','matching','true_false']);
export function shouldAutoReadQuestion(question,enabled,previousIndex,index,expired=false){
  return !!enabled&&!expired&&previousIndex!==index&&!question.terkirim&&
    autoReadableTypes.has(question.tipe)&&question.penilaian?.allow_audio_instruction!==false;
}

export function narrationControl(id, label = 'Dengarkan bacaan', inline = false, rich = false) {
  const disclosure = '<small class="narration-ai-disclosure" data-narration-ai-disclosure hidden>Audio dihasilkan menggunakan teknologi AI. <a href="https://huggingface.co/Supertone/supertonic-3/blob/aafc6e32416a594460b32413efc49d7fe4ce6d46/LICENSE" target="_blank" rel="noopener noreferrer">Supertonic 3 · OpenRAIL-M</a></small>';
  if (inline) return `<span class="narration-inline" data-narration="${esc(id)}"><button class="narration-speaker" type="button" data-narration-play aria-label="${esc(label)}" title="${esc(label)}">${speaker}</button><span class="narration-message" role="status" aria-live="polite" data-narration-status></span>${disclosure}</span>`;
  if (rich) return `<div class="practice-narration" data-narration="${esc(id)}"><button class="btn" type="button" aria-label="${esc(label)}" data-narration-play><span class="exercise-audio-icon">${speaker}</span><span class="audio-copy"><small>DENGARKAN</small><strong data-narration-label>${esc(label)}</strong><small>Tekan untuk mendengarkan</small></span></button><button class="btn" type="button" data-narration-replay hidden>Ulangi</button><p role="status" aria-live="polite" data-narration-status></p>${disclosure}</div>`;
  return `<div data-narration="${esc(id)}"><button class="btn" type="button" data-narration-play>${speaker} ${esc(label)}</button><button class="btn" type="button" data-narration-replay hidden>Ulangi</button><p role="status" aria-live="polite" data-narration-status></p>${disclosure}</div>`;
}

export function bindNarration(root, ctx, references) {
  const epoch = ctx.epoch();
  const controls = {};
  for (const [id, path] of Object.entries(references)) {
    const box = root.querySelector(`[data-narration="${id}"]`);
    if (!box) continue;
    const play = box.querySelector('[data-narration-play]'), replay = box.querySelector('[data-narration-replay]'), status = box.querySelector('[data-narration-status]'), disclosure = box.querySelector('[data-narration-ai-disclosure]');
    const label = play.getAttribute?.('aria-label') || play.textContent || 'Dengarkan bacaan';
    let serial = 0, busy = false, aiGenerated = false;
    const valid = ticket => ticket === serial && box.isConnected && ctx.isCurrent(epoch);
    const show = () => {
      if (!box.isConnected || !ctx.isCurrent(epoch)) { serial++; ctx.audio.removeEventListener('change', show); return; }
      const own = ctx.audio.key === path;
      const playing = own && ctx.audio.state === 'playing';
      const action = playing ? 'Jeda bacaan' : own && ctx.audio.state === 'paused' ? 'Lanjutkan bacaan' : own && !replay && ctx.audio.state === 'replay' ? 'Ulangi bacaan' : label;
      if (replay) {
        const richLabel = box.classList?.contains('practice-narration') ? box.querySelector('[data-narration-label]') : null;
        (richLabel || play).textContent = action;
        if (richLabel) play.classList.toggle('is-playing', playing);
        replay.hidden = !(own && ['playing', 'paused', 'replay'].includes(ctx.audio.state));
      } else {
        play.setAttribute('aria-label', action);
        play.title = action;
        play.classList.toggle('is-playing', playing);
      }
      if (own) status.textContent = ctx.audio.state === 'error' ? ctx.audio.error :
        (replay ? {loading:'Memuat audio…', playing:'Sedang dibacakan.', paused:'Audio dijeda.', replay:'Bacaan selesai.'}[ctx.audio.state] || '' : '');
      if (disclosure) disclosure.hidden = !aiGenerated;
      if (busy && ctx.audio.key !== path) serial++;
    };
    ctx.audio.addEventListener('change', show);
    async function start(restart = false) {
      if (busy) return;
      if (['recording', 'loading'].includes(ctx.mic?.state)) { status.textContent = 'Hentikan perekaman sebelum mendengarkan bacaan.'; return; }
      if (!restart && ctx.audio.key === path && ctx.audio.player && ctx.audio.state === 'playing') { ctx.audio.player.pause(); ctx.audio.update('paused'); return; }
      if (!restart && ctx.audio.key === path && ctx.audio.player && (ctx.audio.state === 'paused' || (!replay && ctx.audio.state === 'replay'))) {
        const player=ctx.audio.player, ticket=ctx.audio.serial;
        if (ctx.audio.state === 'replay') player.currentTime = 0;
        try { await player.play(); if(ctx.audio.player===player && ctx.audio.serial===ticket && ctx.isCurrent(epoch))ctx.audio.update('playing'); } catch { if(ctx.audio.serial===ticket)ctx.audio.update('error', 'Audio tidak dapat dilanjutkan. Tekan ulangi.'); } return;
      }
      ctx.audio.stop(); ctx.audio.key = path;
      const ticket = ++serial, audioTicket = ctx.audio.serial;
      busy = true; play.disabled = true; status.textContent = 'Memuat audio…';
      try {
        let {data} = await ctx.api.get(path);
        if (!replay) {
          for (let retry = 0; data.status === 'pending' && retry < 8; retry++) {
            if (!valid(ticket) || ctx.audio.serial !== audioTicket) return;
            status.textContent = 'Menyiapkan suara…';
            await new Promise(resolve => setTimeout(resolve, 750));
            if (!valid(ticket) || ctx.audio.serial !== audioTicket) return;
            ({data} = await ctx.api.get(path));
          }
        }
        if (!valid(ticket) || ctx.audio.serial !== audioTicket) return;
        if (data.status !== 'ready') {
          aiGenerated = false;
          if (disclosure) disclosure.hidden = true;
          status.textContent = data.status === 'pending' ? 'Audio sedang antre. Kamu tetap bisa belajar; periksa kembali nanti.' : data.status === 'error' ? 'Audio gagal disiapkan. Guru dapat meminta pembuatan ulang.' : 'Audio belum tersedia. Kamu tetap bisa membaca teks.';
          return;
        }
        aiGenerated = data.provider === 'supertonic-3';
        if (disclosure) disclosure.hidden = !aiGenerated;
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
    play.onclick = () => start();
    controls[id] = start;
    if (replay) replay.onclick = () => start(true);
  }
  return controls;
}

export async function readQuestion(audio, instruction, stimulus, isCurrent, key) {
  await instruction();
  if (!stimulus || !isCurrent() || audio.key !== key) return;
  if (audio.state === 'replay') { stimulus(); return; }
  if (audio.state !== 'playing') return;
  const ticket = audio.serial;
  const advance = () => {
    if (audio.serial === ticket && audio.state !== 'replay' && audio.state !== 'error') return;
    audio.removeEventListener('change', advance);
    if (audio.serial === ticket && audio.state === 'replay' && isCurrent()) stimulus();
  };
  audio.addEventListener('change', advance);
}
