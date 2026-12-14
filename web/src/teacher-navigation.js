export const teacherSections = [
  {title:'Utama',items:[['ringkasan','Dashboard','guru-nav-home']]},
  {title:'Pengelolaan',items:[['kelas','Kelas','guru-nav-classes'],['siswa','Data Siswa','guru-nav-students']]},
  {title:'Pembelajaran',items:[['materi','Materi Belajar','guru-nav-book'],['studio','Studio Kreasi','menu-studio'],['soal','Bank Soal','menu-questions'],['tugas','Latihan & Tugas','menu-tasks'],['diagnostik','Tes Diagnostik','menu-diagnostic']]},
  {title:'Evaluasi',items:[['rekaman','Evaluasi Suara','menu-recording'],['penilaian-esai','Penilaian Esai','menu-essay'],['perkembangan','Perkembangan Siswa','menu-progress'],['laporan','Laporan','menu-report'],['pendampingan','Pendampingan','menu-support']]},
  {title:'Akun',items:[['profil','Profil','menu-profile']]},
];

export function teacherNavKey(route){
  const path=route.split('?')[0].split('/').filter(Boolean);
  if(path[0]!=='guru')return '';
  if(path[1]==='formulir')return path[2]||'';
  if(path[1]==='penilaian-tugas')return 'tugas';
  if(path[1]==='penilaian-esai')return 'penilaian-esai';
  return path[1]==='lainnya'?'':path[1]||'ringkasan';
}
