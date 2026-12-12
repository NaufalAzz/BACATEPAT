import test from 'node:test';
import assert from 'node:assert/strict';
import {teacherSections,teacherNavKey} from '../src/teacher-navigation.js';

test('teacher sidebar destinations are unique and cover existing modules',()=>{
  const paths=teacherSections.flatMap(section=>section.items.map(item=>item[0]));
  assert.equal(new Set(paths).size,paths.length);
  for(const path of ['ringkasan','kelas','siswa','materi','soal','tugas','diagnostik','rekaman','penilaian-esai','perkembangan','laporan','pendampingan','profil'])assert.ok(paths.includes(path),path);
});

test('nested teacher routes keep their parent navigation active',()=>{
  for(const [route,expected] of [
    ['/guru/siswa/900201','siswa'],['/guru/kelas/900101','kelas'],
    ['/guru/formulir/soal?id=12','soal'],['/guru/formulir/diagnostik?id=5','diagnostik'],
    ['/guru/soal/12?preview=1','soal'],['/guru/tugas/12/ubah','tugas'],
    ['/guru/penilaian-tugas/12','tugas'],['/guru/penilaian-esai/practice/12','penilaian-esai'],
    ['/guru/rekaman?recording=4','rekaman'],['/guru/lainnya','']
  ])assert.equal(teacherNavKey(route),expected,route);
});
