export const teacherSections = [
  {title:'Utama',items:[['ringkasan','Dashboard','guru-nav-home']]},
  {title:'Pengelolaan',items:[['kelas','Kelas','guru-nav-classes'],['siswa','Data Siswa','guru-nav-students']]},
  {title:'Pembelajaran',items:[['materi','Materi Belajar','guru-nav-book'],['soal','Bank Soal','menu-questions'],['tugas','Latihan & Tugas','menu-questions'],['diagnostik','Tes Diagnostik','menu-diagnostic']]},
  {title:'Evaluasi',items:[['rekaman','Evaluasi Suara','menu-recording'],['penilaian-esai','Penilaian Esai','menu-questions'],['perkembangan','Perkembangan Siswa','menu-progress'],['laporan','Laporan','menu-report'],['pendampingan','Pendampingan','menu-progress']]},
  {title:'Akun',items:[['profil','Profil','guru-nav-students']]},
];

export function teacherNavKey(route){
  const path=route.split('?')[0].split('/').filter(Boolean);
  if(path[0]!=='guru')return '';
  if(path[1]==='formulir')return path[2]||'';
  if(path[1]==='penilaian-tugas')return 'tugas';
  if(path[1]==='penilaian-esai')return 'penilaian-esai';
  return path[1]==='lainnya'?'':path[1]||'ringkasan';
}
