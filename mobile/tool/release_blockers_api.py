"""Exercise the isolated QA API; never point this script at a user database."""
import json, time, uuid
from pathlib import Path
from urllib.request import Request,urlopen
from urllib.error import HTTPError
ROOT=Path(__file__).resolve().parents[1]
OUT=ROOT/'review/release-blockers'
BASE='http://127.0.0.1:8008/api/v1/'
checks=[]
def call(method,path,body=None,token=None,status=200):
    headers={'Accept':'application/json','Content-Type':'application/json'}
    if token: headers['Authorization']='Bearer '+token
    req=Request(BASE+path,method=method,headers=headers,data=None if body is None else json.dumps(body).encode())
    for retry in range(2):
        try: response=urlopen(req,timeout=30)
        except HTTPError as error: response=error
        if response.status!=429: break
        time.sleep(min(60,int(response.headers.get('Retry-After','60'))))
    raw=response.read()
    checks.append({'method':method,'path':path,'expected':status,'actual':response.status,'result':'PASS' if response.status==status else 'FAIL'})
    assert response.status==status,(path,response.status,raw.decode(errors='replace'))
    return json.loads(raw) if raw else {}
def login(user,password,role):
    return call('POST','auth/login',{'username':user,'password':password,'device_name':'release-blockers-qa','role':role})['data']['token']
def main():
    teacher=login('demo.guru.rina','BacaTepatDemo26!','guru')
    suffix=uuid.uuid4().hex[:8]
    cls=call('POST','guru/kelas',{'nama_kelas':'QA release '+suffix,'tingkat':1,'tahun_ajaran':'2026/2027'},teacher,201)['data']['id']
    name='qa.release.'+suffix
    student_body={'nama':'Siswa QA Rilis','username':name,'password':'QA-only-2026!','kelas_id':cls,'nama_wali':'Wali QA','persetujuan_wali':True,'persetujuan_ai':False}
    student=call('POST','guru/siswa',student_body,teacher,201)['data']['siswa_id']
    profile=call('GET',f'guru/siswa/{student}',token=teacher)['data']
    assert profile['parent_consent']==1 and profile['ai_consent']==0
    call('POST','guru/siswa',dict(student_body,username=name+'.invalid',persetujuan_wali=False,persetujuan_ai=True),teacher,422)
    material=call('POST','guru/materi',{'judul':'Baca lisan QA','aspek':'kata','tingkat_kesulitan':1,'konten':'Buku','status':'aktif'},teacher,201)['data']['id']
    ids=[]
    for aspect in ['huruf','suku_kata','kata','kalimat']:
        body={'pertanyaan':'Pilih jawaban '+aspect,'aspek':aspect,'tingkat_kesulitan':1,'tipe':'pilihan_ganda','penggunaan':'diagnostik','opsi_jawaban':['A','B'],'kunci_jawaban':'A','stimulus':'','petunjuk':'Petunjuk QA','umpan_balik':'Jawaban tepat.'}
        q=call('POST','guru/soal',body,teacher,201)['data']['id'];ids.append(q)
        call('PATCH',f'guru/soal/{q}/review',{'status_review':'disetujui'},teacher)
    oral=call('POST','guru/soal',{'pertanyaan':'Bacalah kata ini','aspek':'kata','tingkat_kesulitan':1,'tipe':'baca_lisan','penggunaan':'latihan','materi_id':material,'teks_target':'Buku'},teacher,201)['data']['id']
    call('PATCH',f'guru/soal/{oral}/review',{'status_review':'disetujui'},teacher)
    diag=call('POST','guru/diagnostik',{'judul':'Diagnostik QA Rilis','kelas_id':cls,'soal':[{'soal_id':q,'urutan':i+1} for i,q in enumerate(ids)]},teacher,201)['data']['id']
    call('PATCH',f'guru/diagnostik/{diag}/status',{'status':'aktif'},teacher)
    call('PATCH',f'guru/siswa/{student}/pendampingan',{'perlu_pendampingan':True},teacher)
    assert call('GET',f'guru/siswa/{student}',token=teacher)['data']['teacher_support_required']==1
    call('PATCH',f'guru/siswa/{student}/pendampingan',{'perlu_pendampingan':False},teacher)
    call('PUT',f'guru/siswa/{student}/rekomendasi',{'materi_id':material,'alasan':'Latihan membaca lisan'},teacher)
    call('POST','guru/ai/materi',{'aspek':'huruf','tingkat':1,'tema':'QA','jumlah':1},teacher,503)
    call('POST','guru/kelas',{'nama_kelas':'','tingkat':9,'tahun_ajaran':'2026/2027'},teacher,422)
    call('GET','guru/siswa',status=401)
    token=login(name,'QA-only-2026!','siswa')
    call('POST','guru/kelas',{'nama_kelas':'Dilarang','tingkat':1,'tahun_ajaran':'2026/2027'},token,403)
    call('GET','guru/rekaman',token=token,status=403)
    call('GET','siswa/diagnostik/aktif',token=token)
    attempt=call('POST','siswa/diagnostik/mulai',{'tes_id':diag},token,201)['data']
    assert all('kunci_jawaban' not in row and 'is_correct' not in row for row in attempt['soal'])
    call('POST',f"siswa/diagnostik/hasil/{attempt['hasil_id']}/selesai",{},token,422)
    call('POST',f"siswa/diagnostik/hasil/{attempt['hasil_id']}/jawaban",{'soal_id':ids[0],'jawaban':'INVALID'},token,422)
    call('GET',f"siswa/diagnostik/hasil/{attempt['hasil_id']}/soal",token=token)
    call('GET','siswa/latihan/hasil/999999999/soal',token=token,status=404)
    call('POST','auth/logout',{},token)
    token=login(name,'QA-only-2026!','siswa')
    assert call('POST','siswa/diagnostik/mulai',{'tes_id':diag},token)['data']['hasil_id']==attempt['hasil_id']
    call('POST','auth/logout',{},token)
    call('POST','auth/logout',{},teacher)
    (OUT/'fixture.json').write_text(json.dumps({'student':student,'username':name,'class':cls,'material':material,'oral':oral,'diagnostic':diag,'questions':ids},indent=2),encoding='utf-8')
if __name__ == '__main__':
    try: main()
    finally:
        (OUT/'api-contract-results.json').write_text(json.dumps(checks,indent=2),encoding='utf-8')
        print(json.dumps({'PASS':sum(c['result']=='PASS' for c in checks),'FAIL':sum(c['result']=='FAIL' for c in checks)}))
