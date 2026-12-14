export function loadingContent(route='') {
  const path=route.split('?')[0];
  const kind=path.startsWith('/guru/formulir/')?'form':/^\/guru\/(siswa|kelas|materi|soal|tugas|diagnostik|rekaman|laporan)$/.test(path)?'table':/^\/siswa\/materi\/\d+$/.test(path)?'reader':'cards';
  const preview=kind==='cards'?'<i></i><i></i>':'<i></i><i></i><i></i>';
  return `<section class="route-loading route-loading--${kind}" role="status" aria-live="polite"><span class="route-loading-mark" aria-hidden="true"></span><div><strong>Memuat halaman</strong><p>Konten sedang diperbarui.</p></div><div class="route-loading-lines" aria-hidden="true"><i></i><i></i><i></i></div><div class="route-loading-preview" aria-hidden="true">${preview}</div></section>`;
}
