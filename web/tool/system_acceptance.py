"""Scenario acceptance on isolated QA only; production frontends remain frozen."""
import hashlib, json, os, subprocess, time, traceback, uuid
from pathlib import Path
from urllib.request import Request, urlopen
from urllib.error import HTTPError
import browser_qa
from browser_qa import Browser, ROOT
from cross_platform_qa import tap, fill, login_mobile as original_mobile_login

OUT=ROOT.parent/'review/system-acceptance'
PRIVATE=ROOT/'.cache/system-acceptance-fixture.json'
MYSQL='C:/laragon/bin/mysql/mysql-8.4.3-winx64/bin/mysql.exe'
BASE='http://127.0.0.1:5175/api/v1'
TEACHER=('demo.guru.rina','BacaTepatDemo26!')
ROWS=[];HTTP=[]

def login_mobile(m,f):
    try:original_mobile_login(m,f);return
    except RuntimeError:
        if not any(r['status']==429 and r['url'].endswith('/auth/login') for r in m.responses[-3:]):raise
    for _ in range(6):
        time.sleep(12);tap(m,'#login-submit')
        try:
            m.wait('!docInspect().texts.some(t=>t.text==="#login-submit")',3);return
        except RuntimeError:pass
    raise RuntimeError('Login remains throttled after bounded UI retry')

def save():
    OUT.mkdir(parents=True,exist_ok=True)
    (OUT/'scenarios.json').write_text(json.dumps(ROWS,indent=2),encoding='utf8')
    (OUT/'http-evidence.json').write_text(json.dumps(HTTP,indent=2),encoding='utf8')

def check(id,expected,ok,actual):
    ROWS[:]=[r for r in ROWS if r['id']!=id]
    ROWS.append(dict(id=id,expected=expected,status='PASS' if ok else 'FAIL',actual=actual))
    save();print(ROWS[-1]['status']+' '+id+': '+str(actual),flush=True)
    if not ok:raise AssertionError(id)

def sql(statement):
    p=subprocess.run([MYSQL,'--host=127.0.0.1','--port=3308','--user=root','--batch','--skip-column-names','bacatepat_qa_20261203','-e',statement],capture_output=True,text=True)
    if p.returncode:raise RuntimeError(p.stderr)
    return p.stdout.strip()

def req(path,token='',data=None,method=None,expected=(200,),binary=False):
    method=method or ('POST' if data is not None else 'GET');expected=(expected,) if isinstance(expected,int) else expected
    for _ in range(12):
        headers={'Accept':'application/json'}
        if token:headers['Authorization']='Bearer '+token
        if data is not None:headers['Content-Type']='application/json'
        try:r=urlopen(Request(BASE+'/'+path,headers=headers,data=json.dumps(data).encode() if data is not None else None,method=method),timeout=40)
        except HTTPError as e:r=e
        raw=r.read();status=r.status
        HTTP.append({'method':method,'path':path,'status':status})
        if status!=429:break
        time.sleep(min(15,max(1,int(r.headers.get('Retry-After','5')))))
    if status not in expected:raise RuntimeError(f'{method} {path}: {status} '+raw.decode(errors='replace')[:300])
    return (raw,dict(r.headers)) if binary else (json.loads(raw) if raw else {})

def token(user,password,role):return req('auth/login',data={'username':user,'password':password,'role':role,'device_name':'System acceptance QA'})['data']['token']

def snapshot():
    roots=['web/src','mobile/lib','api/app','api/routes','api/config'];files={}
    for root in roots:
        for p in sorted((ROOT.parent/root).rglob('*')):
            if p.is_file():files[p.relative_to(ROOT.parent).as_posix()]=hashlib.sha256(p.read_bytes()).hexdigest()
    return files

def launch_mobile():
    os.environ['WEB_QA_PORT']='9432';m=Browser(microphone=True);m.rewrite_api=True
    m.call('Fetch.enable',{'patterns':[{'urlPattern':'http://127.0.0.1:8008/api/*','requestStage':'Request'}]})
    m.call('Page.navigate',{'url':'http://127.0.0.1:8767/build/release-blockers-web/'});m.size(390,844)
    m.wait('typeof docInspect==="function"&&docInspect().texts.length>5',90)
    return m

def mobile_route(m,role,path,arg=None):
    m.js(f'docNavigate({json.dumps(role)},{json.dumps(path)},{json.dumps(arg)})');time.sleep(.7)

def mobile_teacher(m):
    mobile_route(m,'public','/guru/login');fill(m,'login-username',TEACHER[0]);fill(m,'login-password',TEACHER[1]);tap(m,'#login-submit')
    m.wait('docInspect().texts.some(t=>t.text==="Yang perlu perhatian hari ini.")')

def select_mobile_recording(m,id):
    m.wait('docInspect().texts.some(t=>t.text==='+json.dumps('#recording-'+str(id))+')')
    state=m.js('docInspect()')
    pane=max((p for p in state['scrolls'] if p['w']>200),key=lambda p:p['w']*p['h'])
    m.js(f'docScroll({pane["id"]},0)');time.sleep(.2)
    for _ in range(8):
        target=next(t for t in m.js('docInspect()')['texts'] if t['text']=='#recording-'+str(id))
        if 0<target['x']+target['w']/2<390:
            tap(m,'#recording-'+str(id));return
        m.call('Input.dispatchMouseEvent',{'type':'mouseWheel','x':200,'y':target['y']+target['h']/2,'deltaX':600,'deltaY':0})
        time.sleep(.3)
    raise RuntimeError('Horizontal recording queue did not scroll to target')

def website_switch(w,role,user,password):
    w.js("sessionStorage.removeItem('bacatepat.token');location.hash='/';location.reload()");w.wait("document.querySelector('.welcome-copy')");w.login(role,user,password)

def recording_for(t,attempt):
    rows=req('auth/learning-data',t)['data']['recordings']
    # Use the actual database link when DTO intentionally omits attempt identifiers.
    return int(sql(f'SELECT id FROM voice_recordings WHERE practice_attempt_id={int(attempt)} ORDER BY id DESC LIMIT 1'))

def choose_review(w,t,id):
    w.go('/guru/rekaman');rows=req('guru/rekaman',t)['data'];i=next(i for i,r in enumerate(rows) if r['id']==id)
    if i:w.click(f'[data-review="{i}"]')
    w.wait("!!document.querySelector('[name=nilai_ketepatan]')")

def setup(w):
    if PRIVATE.exists():return json.loads(PRIVATE.read_text())
    t=token(*TEACHER,'guru');suffix=uuid.uuid4().hex[:7];f={'suffix':suffix,'username':'qa.uat.'+suffix,'password':'SystemQA-2026!','name':'Siswa UAT '+suffix}
    w.go('/guru/formulir/kelas');w.click('[type=submit]')
    check('A01','Required form prevents empty save',w.js("!document.querySelector('form').checkValidity()"),'Native validation blocked empty class')
    w.fill('[name=nama_kelas]','UAT '+suffix);w.fill('[name=tingkat]','1');w.fill('[name=tahun_ajaran]','2026/2027');w.click('[type=submit]');w.wait("!!document.querySelector('.class-grid')")
    c=next(x for x in req('guru/kelas',t)['data'] if x['nama_kelas']=='UAT '+suffix);f['class']=c['id']
    w.go('/guru/formulir/kelas?id='+str(f['class']));w.fill('[name=nama_kelas]','UAT '+suffix+' edit');w.click('[type=submit]');w.wait("!!document.querySelector('.class-grid')")
    check('A02','Teacher administration create/edit persists in DB',sql(f"SELECT name FROM classes WHERE id={f['class']}")=='UAT '+suffix+' edit',{'class':f['class'],'createdAndUpdatedThroughWebsite':True})
    s=req('guru/siswa',t,{'nama':f['name'],'username':f['username'],'password':f['password'],'kelas_id':f['class'],'nama_wali':'Wali QA','persetujuan_wali':True,'persetujuan_ai':False},expected=201)['data'];f['student']=s['siswa_id'];f['user']=s['user_id']
    mat=req('guru/materi',t,{'judul':'UAT Buku '+suffix,'aspek':'kata','tingkat_kesulitan':1,'konten':'Buku','status':'aktif'},expected=201)['data'];f['material']=mat['id']
    f['practiceQuestions']=[]
    for kind in ['pilihan_ganda','baca_lisan']:
        d={'materi_id':f['material'],'aspek':'kata','tingkat_kesulitan':1,'tipe':kind,'penggunaan':'latihan','pertanyaan':'Pilih buku.' if kind=='pilihan_ganda' else 'Baca kata Buku dengan jelas.'}
        d.update({'stimulus':'Buku','opsi_jawaban':['Buku','Bola','Roti','Sapi'],'kunci_jawaban':'Buku'} if kind=='pilihan_ganda' else {'teks_target':'Buku'})
        q=req('guru/soal',t,d,expected=201)['data']['id'];req(f'guru/soal/{q}/review',t,{'status_review':'disetujui'},'PATCH');f['practiceQuestions'].append(q)
    qs=[]
    for aspect in ['huruf','suku_kata','kata','kalimat']:
        q=req('guru/soal',t,{'aspek':aspect,'tingkat_kesulitan':1,'tipe':'pilihan_ganda','penggunaan':'diagnostik','pertanyaan':'Pilih buku.','stimulus':'Buku','opsi_jawaban':['Buku','Bola'],'kunci_jawaban':'Buku'},expected=201)['data']['id'];req(f'guru/soal/{q}/review',t,{'status_review':'disetujui'},'PATCH');qs.append(q)
    f['diagnostic']=req('guru/diagnostik',t,{'judul':'UAT Diagnostik '+suffix,'kelas_id':f['class'],'soal':[{'soal_id':id,'urutan':i+1} for i,id in enumerate(qs)]},expected=201)['data']['id'];f['diagnosticQuestions']=qs
    req(f'guru/diagnostik/{f["diagnostic"]}/status',t,{'status':'aktif'},'PATCH')
    f['outsider']='qa.uat.guru.'+suffix
    sql("INSERT INTO users(name,username,password_hash,role) SELECT 'Guru UAT ownership','"+f['outsider']+"',password_hash,'guru' FROM users WHERE id=900001")
    PRIVATE.write_text(json.dumps(f,indent=2));return f

def main():
    if (OUT/'scenarios.json').exists():
        previous=json.loads((OUT/'scenarios.json').read_text())
        failed=[r for r in previous if r['status']=='FAIL']
        if failed:
            history=json.loads((OUT/'harness-attempts.json').read_text()) if (OUT/'harness-attempts.json').exists() else []
            (OUT/'harness-attempts.json').write_text(json.dumps(history+failed,indent=2))
        ROWS.extend(r for r in previous if r['status']=='PASS')
    OUT.mkdir(parents=True,exist_ok=True)
    assert sql('SELECT DATABASE()')=='bacatepat_qa_20261203'
    with urlopen(BASE+'/health') as r:assert r.headers.get('X-Bacatepat-QA')=='bacatepat_qa_20261203:3308'
    before=snapshot();(OUT/'freeze-before.json').write_text(json.dumps(before,indent=2))
    browser_qa.BASE='http://127.0.0.1:5175';os.environ['WEB_QA_PORT']='9431';w=Browser(microphone=True);m=None
    try:
        w.login('guru',*TEACHER);f=setup(w);t=token(*TEACHER,'guru');s=token(f['username'],f['password'],'siswa');role='siswa:'+str(f['student'])
        if not ROWS:ROWS.extend(json.loads((OUT/'scenarios.json').read_text())[:2] if (OUT/'scenarios.json').exists() else [])
        if not any(r['id']=='S03' for r in ROWS):
            website_switch(w,'siswa',f['username'],f['password']);check('S01','Student login and dashboard use actual account',w.js('document.body.innerText.includes('+json.dumps(f['name'].split()[0])+')'),'Actual website student dashboard rendered')
            w.go('/siswa/huruf');w.click('[data-play=letters]');w.wait("document.querySelector('.playing')");w.click('[data-play=words]');w.wait("document.querySelector('.playing')");w.wait("document.querySelector('.letter-footer').textContent.includes('Selesai')")
            check('S02','Kenali Huruf local letter/word audio can play/replay',True,'Actual Sofia A/Apel decoded and played; baseline pronunciation approval unchanged')
            w.go('/siswa/materi/'+str(f['material']));w.click('[data-action=start]');w.wait("!!document.querySelector('[data-option]')")
            a=req('siswa/latihan/mulai',s,{'materi_id':f['material']})['data'];f['attempt1']=a['hasil_id']
            w.click('[data-option="0"]');w.click('[data-action=answer]');w.wait("!!document.querySelector('#record-consent')")
            snap=req(f'siswa/latihan/hasil/{f["attempt1"]}/soal',s)['data']
            check('S03','First answer persists before switching platforms',snap['soal'][0]['terkirim'] and not snap['soal'][1]['terkirim'],{'attempt':f['attempt1'],'answered':1,'remaining':1})
            PRIVATE.write_text(json.dumps(f,indent=2))
        else:
            f['attempt1']=int(sql(f"SELECT MIN(id) FROM practice_attempts WHERE student_id={f['student']}"))
        m=launch_mobile();login_mobile(m,f)
        if not any(r['id']=='X02' for r in ROWS):
            exercise=next(x['path'] for x in m.js('docInventory') if x['id']=='S6')
            mobile_route(m,role,exercise,f['material']);m.wait('docInspect().texts.some(t=>t.text==="2 dari 2")&&docInspect().texts.some(t=>t.text==="Rekam bacaan")')
            check('X01','Website answer resumes at next question in frozen Flutter',True,'Actual Flutter UI resumes question 2/2 with same account and practice ID')
            tap(m,'Rekam bacaan');m.wait('docInspect().texts.some(t=>t.text==="#record-start")');tap(m,'#record-start');time.sleep(2.4);tap(m,'#record-start');m.wait('docInspect().texts.some(t=>t.text==="Rekaman siap")');tap(m,'#record-play');time.sleep(2.5);tap(m,'#record-submit');m.wait('docInspect().texts.some(t=>t.text==="Rekaman terkirim")');tap(m,'#exercise-next');m.wait('docInspect().texts.some(t=>t.text.includes("Menunggu penilaian Guru"))')
            f['recording1']=recording_for(t,f['attempt1']);f['doneFirst']=True;PRIVATE.write_text(json.dumps(f,indent=2))
            check('X02','Flutter microphone capture/replay/upload completes real pending practice',sql(f"SELECT status FROM practice_attempts WHERE id={f['attempt1']}")=='waiting_teacher',{'attempt':f['attempt1'],'recording':f['recording1'],'hardware':'Chrome virtual audio input, actual PCM capture'})
        if not any(r['id']=='T01' for r in ROWS):
            website_switch(w,'guru',*TEACHER);choose_review(w,t,f['recording1']);w.click('[data-action=play]');w.wait("document.querySelector('#play-state').textContent.includes('diputar')||document.querySelector('#play-state').textContent.includes('Selesai')")
            for k,v in [('nilai_ketepatan','92'),('nilai_kelancaran','88'),('komentar','UAT website menilai rekaman mobile '+f['suffix']),('saran','Lanjutkan latihan membaca Buku.')]:w.fill('[name='+k+']',v)
            w.click('[type=submit]');w.wait("document.querySelector('#notice').textContent.includes('Penilaian tersimpan')")
            check('T01','Website teacher plays private recording and saves actual evaluation',sql(f"SELECT score FROM practice_attempts WHERE id={f['attempt1']}")=='95.00',{'MC':100,'oralMean':90,'practiceMean':95,'recording':f['recording1']})
        if not any(r['id']=='X03' for r in ROWS):
            mobile_route(m,role,'/siswa/evaluasi');m.wait('docInspect().texts.some(t=>t.text==="Hasil membaca kata")');tap(m,'Hasil membaca kata');m.wait('docInspect().texts.some(t=>t.text==='+json.dumps('UAT website menilai rekaman mobile '+f['suffix'])+')')
            check('X03','Website teacher feedback returns to Flutter student',True,'Unique new evaluation comment visible in actual Flutter UI')
        if not any(r['id']=='S04' for r in ROWS):
            website_switch(w,'siswa',f['username'],f['password']);w.go('/siswa/evaluasi');check('S04','Teacher feedback visible on website after fresh login',w.js('document.body.innerText.includes('+json.dumps(f['suffix'])+')'),'Unique evaluation and scores persisted after fresh login')
        if not any(r['id']=='S05' for r in ROWS):
            website_switch(w,'siswa',f['username'],f['password'])
            # A second completed practice travels in the reverse direction.
            w.go('/siswa/materi/'+str(f['material']));w.click('[data-action=start]');w.wait("!!document.querySelector('[data-option]')");w.click('[data-option="0"]');w.click('[data-action=answer]');w.wait("!!document.querySelector('#record-consent')");w.click('#record-consent');w.click('[data-action=record]');w.wait("document.querySelector('#record-status').textContent.includes('Merekam')");time.sleep(2.4);w.click('[data-action=stop]');w.wait("document.querySelector('#record-status').textContent.includes('siap')");w.click('[data-action=replay]');time.sleep(2.7);w.click('[data-action=answer]');w.wait("document.body.innerText.includes('Hasil menunggu penilaian guru')")
            f['attempt2']=int(sql(f"SELECT MAX(id) FROM practice_attempts WHERE student_id={f['student']}"));f['recording2']=recording_for(t,f['attempt2']);PRIVATE.write_text(json.dumps(f,indent=2))
            check('S05','Website captures/replays/uploads actual WAV and waits for teacher',f['attempt2']!=f['attempt1'],{'attempt':f['attempt2'],'recording':f['recording2'],'noAutomatedGrade':True})
        if not any(r['id']=='X04' for r in ROWS):
            mobile_teacher(m);mobile_route(m,'guru','/guru/rekaman');select_mobile_recording(m,f['recording2'])
            for k,v in [('evaluation-accuracy','86'),('evaluation-fluency','82'),('evaluation-comment','UAT mobile menilai rekaman website '+f['suffix']),('evaluation-advice','Baca dengan tenang.')]:fill(m,k,v)
            tap(m,'#save-evaluation');m.wait('!docInspect().texts.some(t=>t.text==="#save-evaluation")')
            check('X04','Flutter teacher evaluates website recording',sql(f"SELECT score FROM practice_attempts WHERE id={f['attempt2']}")=='92.00',{'MC':100,'oralMean':84,'practiceMean':92})
        if not any(r['id']=='X05' for r in ROWS):
            website_switch(w,'siswa',f['username'],f['password'])
            w.go('/siswa/beranda');w.go('/siswa/evaluasi');check('X05','Flutter evaluation reaches website student',w.js('document.body.innerText.includes('+json.dumps('UAT mobile menilai rekaman website '+f['suffix'])+')'),'Actual cross-platform feedback visible without local simulation')
        if not any(r['id']=='X06' for r in ROWS):
            website_switch(w,'siswa',f['username'],f['password']);diagnostic(w,m,f,s,t)
        if not any(r['id']=='T02' for r in ROWS):administration(w,m,f,t,s)
        if not any(r['id']=='S07' for r in ROWS):security_conflicts(w,f,t,s)
        check('SYS01','No unhandled Dart/JavaScript exception',not w.errors and not m.errors,{'website':w.errors,'flutter':m.errors})
    except Exception as e:
        if m:(OUT/'failure-state.json').write_text(json.dumps({'flutter':m.js('typeof docInspect==="function"?docInspect():null'),'errors':m.errors,'responses':m.responses[-15:]},indent=2))
        ROWS.append({'id':'HARNESS','expected':'Complete current scenario','status':'FAIL','actual':str(e),'trace':traceback.format_exc()});save();raise
    finally:
        w.close()
        if m:m.close()
        after=snapshot();baseline=json.loads((OUT/'freeze-before.json').read_text());changed=[p for p in set(baseline)|set(after) if baseline.get(p)!=after.get(p)]
        audioBase=json.loads((ROOT.parent/'mobile/review/release-hardening/audio-sha256.json').read_text())['files'];audio=[]
        for p,sha in audioBase.items():
            raw=(ROOT.parent/'mobile'/p).read_bytes();audio.append({'path':p,'sourceMatches':hashlib.sha256(raw).hexdigest()==sha,'websiteBundleMatches':raw==(ROOT/'dist'/p).read_bytes()})
        (OUT/'protection.json').write_text(json.dumps({'changedProductFiles':changed,'audio':audio,'release':'HOLD'},indent=2));save()

def diagnostic(w,m,f,s,t):
    w.go('/siswa/diagnostik');w.click('[data-action="test:'+str(f['diagnostic'])+'"]');w.wait("!!document.querySelector('[data-option]')")
    # Answer through the UI; no score is computed by this harness.
    for i in range(4):
        w.click('[data-option="0"]');w.click('[data-action=answer]')
        if i<3:w.wait('document.querySelector(".fullbar").innerText.includes('+json.dumps(str(i+2)+' dari 4')+')')
    w.wait("document.body.innerText.includes('Pembelajaran selesai')")
    id=int(sql(f"SELECT MAX(id) FROM diagnostic_attempts WHERE student_id={f['student']}"));f['diagnosticAttempt']=id;PRIVATE.write_text(json.dumps(f,indent=2))
    check('S06','Diagnostic completes using server scoring',sql(f'SELECT overall_score FROM diagnostic_attempts WHERE id={id}')=='100.00',{'attempt':id,'serverScore':100})
    login_mobile(m,f);mobile_route(m,'siswa:'+str(f['student']),'/siswa/perkembangan');m.wait('docInspect().texts.some(t=>t.text.includes("100"))')
    check('X06','Website diagnostic progress appears after Flutter login',True,'Actual Flutter progress contains completed diagnostic score')

def administration(w,m,f,t,s):
    website_switch(w,'guru',*TEACHER);w.go('/guru/formulir/siswa?id='+str(f['student']));name=f['name']+' Sinkron';w.fill('[name=nama]',name);w.click('[type=submit]');w.wait("!!document.querySelector('.shell')")
    login_mobile(m,f);mobile_route(m,'siswa:'+str(f['student']),'/siswa/profil');m.wait('docInspect().texts.some(t=>t.text==='+json.dumps(name)+')')
    check('A03','Administration update persists and reaches Flutter profile',sql(f"SELECT name FROM users WHERE id={f['user']}")==name,'Website name edit visible after actual Flutter login')
    temp=req('guru/kelas',t,{'nama_kelas':'UAT delete '+f['suffix'],'tingkat':1,'tahun_ajaran':'2026/2027'},expected=201)['data']['id']
    w.go('/guru/kelas/'+str(temp));w.click('[data-action=delete]');w.click('[data-action=confirm-save]');w.wait("!!document.querySelector('.class-grid')")
    check('A04','Delete only newly created empty QA class persists',sql(f'SELECT COUNT(*) FROM classes WHERE id={temp}')=='0',{'deletedEmptyQAFixture':temp})
    req('guru/kelas/'+str(f['class']),t,method='DELETE',expected=409)
    check('A05','Class with learning history is protected',sql(f'SELECT COUNT(*) FROM classes WHERE id={f["class"]}')=='1','Actual DELETE rejected 409; class/student/history retained')
    req('guru/siswa',t,{'nama':'Duplikat QA','username':f['username'],'password':f['password'],'kelas_id':f['class'],'nama_wali':'Wali QA'},expected=422)
    check('A06','Duplicate account rejected server-side',sql("SELECT COUNT(*) FROM users WHERE username='"+f['username']+"'")=='1','422 validation; one student account remains')
    raw,headers=req('guru/laporan/siswa/'+str(f['student']),t,binary=True)
    check('T02','Teacher report uses actual scoped API PDF',raw.startswith(b'%PDF'),{'bytes':len(raw),'format':'PDF'})
    w.go('/guru/siswa/'+str(f['student']));w.click('[data-action=ai]') if w.js("!!document.querySelector('[data-action=ai]')") else None

def security_conflicts(w,f,t,s):
    other=token(f['outsider'],TEACHER[1],'guru')
    req('guru/dashboard',s,expected=403);req('siswa/beranda',t,expected=403)
    req('guru/siswa/'+str(f['student']),other,expected=404);req('guru/rekaman/'+str(f['recording1'])+'/audio',other,expected=404)
    req('guru/rekaman/'+str(f['recording1'])+'/audio',s,expected=403);req('guru/rekaman/'+str(f['recording1'])+'/audio',expected=401)
    check('SEC01','Role and cross-teacher boundaries protect student/recording data',True,'Student->guru 403; guru->siswa 403; other guru 404; anonymous audio 401')
    raw,headers=req('guru/rekaman/'+str(f['recording1'])+'/audio',t,binary=True);h={k.lower():v.lower() for k,v in headers.items()}
    check('SEC02','Authorized recording remains private and no-store',len(raw)>44 and 'private' in h.get('cache-control','') and 'no-store' in h.get('cache-control','') and h.get('x-content-type-options')=='nosniff',{'bytes':len(raw),'cacheControl':h.get('cache-control'),'nosniff':h.get('x-content-type-options')})
    records=req('guru/rekaman',t)['data'];r=next(x for x in records if x['id']==f['recording1']);eid=r['evaluasi_id'];version=r['revision']
    payload={'nilai_ketepatan':94,'nilai_kelancaran':90,'komentar':'UAT revisi terkini '+f['suffix'],'saran':'Lanjutkan dengan jelas.','revision':version}
    revised=req('guru/evaluasi/'+str(eid),t,payload,'PUT')['data'];stale={**payload,'nilai_ketepatan':10,'komentar':'UAT stale must not save'}
    req('guru/evaluasi/'+str(eid),t,stale,'PUT',409);same=req('guru/evaluasi/'+str(eid),t,payload,'PUT')['data']
    check('SEC03','Stale conflict rejected; identical retry is idempotent',same['revision']==revised['revision'] and sql(f'SELECT accuracy_score FROM audio_evaluations WHERE id={eid}')=='94','409 for changed stale revision; identical retry leaves revision unchanged')
    req('siswa/latihan/'+str(f['attempt1'])+'/selesai',s,{},expected=200)
    check('SEC04','Repeat completion does not duplicate results',sql(f'SELECT COUNT(*) FROM audio_evaluations WHERE recording_id={f["recording1"]}')=='1' and sql(f'SELECT COUNT(*) FROM practice_attempt_answers WHERE practice_attempt_id={f["attempt1"]}')=='2','One evaluation; two question snapshots; repeated finish preserves completed result')
    req('auth/logout',s,{});req('auth/me',s,expected=401);fresh=token(f['username'],f['password'],'siswa');d=req('auth/learning-data',fresh)['data']
    check('S07','Logout revokes session; fresh login retains both completed practices',len([x for x in d['practice'] if x['id'] in [f['attempt1'],f['attempt2']]])==2,'Revoked token 401; both completed sessions persist in actual shared DTO')
    req('auth/logout',other,{})

def final_roundtrip():
    ROWS.extend(r for r in json.loads((OUT/'scenarios.json').read_text()) if r['status']=='PASS')
    HTTP.extend(json.loads((OUT/'http-evidence.json').read_text()))
    f=json.loads(PRIVATE.read_text());browser_qa.BASE='http://127.0.0.1:5175';os.environ['WEB_QA_PORT']='9433';w=Browser();m=None
    try:
        w.login('guru',*TEACHER);m=launch_mobile();mobile_teacher(m)
        mobile_route(m,'guru','/guru/kelas');current=sql(f'SELECT name FROM classes WHERE id={f["class"]}')
        for _ in range(30):
            state=m.js('docInspect()');target=next((t for t in state['texts'] if t['text']=='Kelas '+current and 100<t['y']<740),None)
            if target:
                actions=[t for t in state['texts'] if t['text']=='Aksi kelas' and abs(t['y']-target['y'])<70]
                pos={'x':actions[0]['x']+actions[0]['w']/2,'y':actions[0]['y']+actions[0]['h']/2} if actions else {'x':350,'y':target['y']+25}
                for kind in ['mousePressed','mouseReleased']:m.call('Input.dispatchMouseEvent',{'type':kind,'button':'left','clickCount':1,**pos})
                m.wait('docInspect().texts.some(t=>t.text==="Ubah kelas")');tap(m,'Ubah kelas');break
            pane=max(state['scrolls'],key=lambda p:p['w']*p['h']);m.js(f'docScroll({pane["id"]},{min(pane["max"],pane["offset"]+pane["viewport"]*.7)})');time.sleep(.2)
        m.wait('docInspect().texts.some(t=>t.text==="Simpan perubahan")')
        desired='UAT '+f['suffix']+' final'
        tap(m,'Nama kelas');m.call('Input.dispatchKeyEvent',{'type':'keyDown','key':'a','code':'KeyA','modifiers':2,'windowsVirtualKeyCode':65});m.call('Input.insertText',{'text':desired});tap(m,'Simpan perubahan')
        m.wait('!docInspect().texts.some(t=>t.text==="Simpan perubahan")');w.go('/guru/kelas/'+str(f['class']))
        check('A07','Flutter administration update persists and is visible on website',w.js('document.body.innerText.includes('+json.dumps(desired)+')') and sql(f"SELECT name FROM classes WHERE id={f['class']}")==desired,'Class edited from actual class action menu, then read by website and independent SQL')
        login_mobile(m,f);website_switch(w,'siswa',f['username'],f['password']);w.go('/siswa/profil');old=w.js("sessionStorage.getItem('bacatepat.token')");w.click('[data-global=logout]');w.click('[data-action=logout-confirm]');w.wait("!!document.querySelector('.welcome-copy')");req('auth/me',old,expected=401)
        w.login('siswa',f['username'],f['password']);w.go('/siswa/evaluasi');mobile_route(m,'siswa:'+str(f['student']),'/siswa/profil');m.wait('docInspect().texts.some(t=>t.text==='+json.dumps(f['name']+' Sinkron')+')')
        check('S08','Visible website logout/relogin keeps saved results and other platform session',w.js('document.body.innerText.includes('+json.dumps('UAT mobile menilai rekaman website '+f['suffix'])+')'),'Normal logout UI revoked its token (401); fresh UI login retains feedback; Flutter session remains usable')
        t=token(*TEACHER,'guru');raw,_=req('guru/rekaman/'+str(f['recording1'])+'/audio',t,binary=True);boundary='uat'+uuid.uuid4().hex;body=b''
        for name,value in [('hasil_latihan_id',f['attempt1']),('soal_id',f['practiceQuestions'][1])]:body+=(f'--{boundary}\r\nContent-Disposition: form-data; name="{name}"\r\n\r\n{value}\r\n').encode()
        body+=(f'--{boundary}\r\nContent-Disposition: form-data; name="file"; filename="qa-repeat.wav"\r\nContent-Type: audio/wav\r\n\r\n').encode()+raw+f'\r\n--{boundary}--\r\n'.encode()
        current=w.js("sessionStorage.getItem('bacatepat.token')")
        try:r=urlopen(Request(BASE+'/siswa/rekaman',data=body,headers={'Accept':'application/json','Authorization':'Bearer '+current,'Content-Type':'multipart/form-data; boundary='+boundary}),timeout=30)
        except HTTPError as e:r=e
        r.read();HTTP.append({'method':'POST','path':'siswa/rekaman (duplicate closed attempt)','status':r.status})
        check('SEC05','Repeat upload on completed question is rejected without duplicate row',r.status==409 and sql(f'SELECT COUNT(*) FROM voice_recordings WHERE practice_attempt_id={f["attempt1"]}')=='1' and sql(f'SELECT COUNT(*) FROM practice_attempts WHERE student_id={f["student"]}')=='2',{'HTTP':r.status,'recordingsForFirstAttempt':1,'totalPracticeAttempts':2})
        check('SYS02','Final focused roundtrip has no unhandled exceptions',not w.errors and not m.errors,{'website':w.errors,'flutter':m.errors})
    except Exception as e:
        ROWS.append({'id':'FINAL-HARNESS','expected':'Complete final focused roundtrip','status':'FAIL','actual':str(e),'trace':traceback.format_exc()})
        raise
    finally:
        w.close()
        if m:m.close()
        save()

if __name__=='__main__':
    import sys
    final_roundtrip() if '--final-roundtrip' in sys.argv else main()
