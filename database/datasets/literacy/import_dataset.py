import argparse,copy,getpass,json,os,time,urllib.request,urllib.error,urllib.parse,datetime,email.utils
from pathlib import Path
from validate import validate,digest,CLASSES

ROOT=Path(__file__).resolve().parents[3]
TYPE_MAP={'pilihan_ganda':'multiple_choice','jawaban_singkat':'short_answer','esai':'essay','baca_lisan':'oral_reading','pemahaman_audio':'audio_comprehension','susun_kata':'word_arrangement','menjodohkan':'matching','benar_salah':'true_false'}
def decoded(v):return json.loads(v) if isinstance(v,str) else v
def matches(row,p,material):
    common={'teacher_id':900001,'aspect_code':p['aspek'],'level':p['tingkat_kesulitan']}
    if material:
        common.update(title=p['judul'],status='draft',description=p['deskripsi'],objectives=p['tujuan'],estimated_minutes=p['durasi_menit'])
        return all(row.get(k)==v for k,v in common.items()) and decoded(row['content_blocks'])==p['blok'] and row['content']=='\n\n'.join(b['teks'] for b in p['blok'] if b['jenis']=='text')
    common.update(material_id=p['materi_id'],question_type=TYPE_MAP[p['tipe']],usage_scope='practice',review_status='draft',prompt=p['pertanyaan'],stimulus_text=p.get('stimulus'),hint=p.get('petunjuk'),explanation=p.get('umpan_balik'),target_text=p.get('teks_target'))
    assessment={'skor_maksimal':100,**p.get('penilaian',{})}
    options=p.get('opsi_jawaban',['Benar','Salah'] if p['tipe']=='benar_salah' else [])
    actual=[(v['option_text'],bool(v['is_correct'])) for v in row.get('options',[])]
    expected=[(v,v==p.get('kunci_jawaban')) for v in options]
    return all(row.get(k)==v for k,v in common.items()) and decoded(row['assessment'])==assessment and actual==expected

class Client:
    def __init__(self,base):self.base=base;self.token='';self.last=0;self.requests=0;self.writes=0
    def request(self,method,path,payload=None):
        for retry in range(3):
            time.sleep(max(0,1.3-(time.monotonic()-self.last)))
            headers={'Accept':'application/json','Content-Type':'application/json'}
            if self.token:headers['Authorization']='Bearer '+self.token
            req=urllib.request.Request(self.base+'/'+path,data=json.dumps(payload,ensure_ascii=False).encode() if payload is not None else None,method=method,headers=headers)
            self.last=time.monotonic();self.requests+=1
            try:
                with urllib.request.urlopen(req,timeout=35) as r:
                    result=json.loads(r.read())
                    if method=='POST' and path.startswith('guru/'):self.writes+=1
                    return result
            except urllib.error.HTTPError as e:
                if e.code==429:
                    raw=e.headers.get('Retry-After','60')
                    try:delay=max(1,int(raw))
                    except ValueError:delay=max(1,int((email.utils.parsedate_to_datetime(raw)-datetime.datetime.now(datetime.timezone.utc)).total_seconds()))
                    if delay>180:raise RuntimeError(f'HTTP 429: retry after {delay}s; checkpoint retained.') from None
                    print(f'Rate limit: waiting {delay}s.',flush=True);time.sleep(delay+1);continue
                try:body=json.loads(e.read());message=body.get('errors') or body.get('message') or 'Request rejected'
                except Exception:message='Request rejected'
                raise RuntimeError(f'{method} {path}: HTTP {e.code}: {message}') from None
        raise RuntimeError('Rate limit persists; resume later. No creation was retried after an ambiguous response.')
    def inventory(self,kind):
        rows=[];page=1
        while True:
            body=self.request('GET',f'guru/{kind}?page={page}');rows+=body['data']
            if page>=body.get('last_page',1):return rows
            page+=1

def save(path,state):
    tmp=path.with_suffix('.tmp');tmp.write_text(json.dumps(state,ensure_ascii=False,indent=2),encoding='utf8');tmp.replace(path)

def run(args):
    data=validate(include_audio=False);fingerprint=digest(data)
    proof=json.loads(Path(args.backup_proof).read_text())
    assert proof['restore_verified'] and proof['media_verified'],'Verified SQL and media backup required.'
    import hashlib
    for file,key in [(proof['sql'],'sha256'),(proof['media'],'media_sha256')]:
        assert hashlib.sha256(Path(file).read_bytes()).hexdigest()==proof[key],'Backup checksum differs.'
    assert args.database in ['bacatepat',proof['qa']],'Unrecognized database.'
    main=args.database=='bacatepat'
    expected=f'http://127.0.0.1:{8000 if main else 8001}/api/v1'
    assert args.api==expected,'Use the verified local main/QA server.'
    state_path=ROOT/'database/private/imports'/f'literacy-{args.database}.json';state_path.parent.mkdir(parents=True,exist_ok=True)
    lock=state_path.with_suffix('.lock');handle=lock.open('a+b')
    if os.name=='nt':
        import msvcrt
        handle.seek(0);handle.write(b'0');handle.flush();handle.seek(0);msvcrt.locking(handle.fileno(),msvcrt.LK_NBLCK,1)
    else:
        import fcntl
        fcntl.flock(handle,fcntl.LOCK_EX|fcntl.LOCK_NB)
    state=json.loads(state_path.read_text()) if state_path.exists() else {'database':args.database,'api':args.api,'fingerprint':fingerprint,'records':{},'complete':False}
    assert state['fingerprint']==fingerprint and state['api']==args.api,'Dataset or endpoint changed; do not overwrite an existing import.'
    if main:
        runtime=json.loads((ROOT/'.runtime/services.json').read_text(encoding='utf-8-sig'))
        assert runtime['generation']=='HOLD','Main runtime must be HOLD.'
        qa=json.loads((state_path.parent/f"literacy-{proof['qa']}.json").read_text())
        assert qa['complete'] and qa.get('idempotency_verified') and qa['fingerprint']==fingerprint,'Complete QA and idempotency run required.'
    client=Client(args.api)
    try:
        auth=client.request('POST','auth/login',{'username':'rina.marlina','password':os.environ.get('BACATEPAT_IMPORT_PASSWORD') or getpass.getpass('Rina password: '),'device_name':'literacy-dataset-import'})
        client.token=auth['data']['token'];user=client.request('GET','auth/me')['data']
        assert user['id']==900001 and user['username']=='rina.marlina' and user['role']=='guru','Owner mismatch.'
        classes=client.request('GET','guru/kelas')['data'];owned={r['id']:r['nama_kelas'] for r in classes}
        assert all(owned.get(k)==v for k,v in zip(CLASSES,['Kelas 1A','Kelas 1B'])),'Authorized class mismatch.'
        inventory={k:client.inventory(k) for k in ['materi','soal']}
        created=0;reused=0
        for name,items in data.items():
            material=name=='materials';kind='materi' if material else 'soal'
            for item in items:
                key=item['dataset_id'];p=copy.deepcopy(item['payload'])
                if not material:p['materi_id']=state['records'][item['material_ref']]['id']
                old=state['records'].get(key)
                text_key='title' if material else 'prompt';text=p['judul' if material else 'pertanyaan']
                candidates=[r for r in inventory[kind] if r[text_key]==text]
                if old and old.get('id'):candidates=[r for r in candidates if r['id']==old['id']]
                if len(candidates)>1:raise RuntimeError(f'{key}: ambiguous existing content; no write made.')
                if candidates:
                    row=candidates[0]
                    assert matches(row,p,material),f'{key}: existing content differs; not overwritten.'
                    if material:
                        detail=client.request('GET',f"guru/materi/{row['id']}")['data']
                        assert sorted(detail['kelas'])==CLASSES,f'{key}: existing class scope differs.'
                    state['records'][key]={'id':row['id'],'hash':digest(p),'kind':kind};reused+=1
                else:
                    if old:raise RuntimeError(f'{key}: prior attempt missing or ambiguous; reconcile manually before resuming.')
                    if args.verify_only:raise RuntimeError(f'{key}: missing imported record.')
                    state['records'][key]={'hash':digest(p),'kind':kind,'pending':True};save(state_path,state)
                    row=client.request('POST','guru/'+kind,p)['data']
                    state['records'][key]={'id':row['id'],'hash':digest(p),'kind':kind};created+=1
                save(state_path,state)
                if (created+reused)%25==0:print(json.dumps({'checked':created+reused,'created':created,'reused':reused,'database':args.database}),flush=True)
        refreshed={k:client.inventory(k) for k in ['materi','soal']}
        indexes={k:{r['id']:r for r in rows} for k,rows in refreshed.items()}
        for name,items in data.items():
            for item in items:
                rec=state['records'][item['dataset_id']];p=copy.deepcopy(item['payload'])
                if name!='materials':p['materi_id']=state['records'][item['material_ref']]['id']
                assert matches(indexes[rec['kind']][rec['id']],p,name=='materials'),item['dataset_id']
                if name=='materials':
                    detail=client.request('GET',f"guru/materi/{rec['id']}")['data'];assert sorted(detail['kelas'])==CLASSES,item['dataset_id']
        state.update(complete=True,counts={k:len(v) for k,v in data.items()},verified_at=datetime.datetime.now(datetime.timezone.utc).isoformat())
        if created==0:state['idempotency_verified']=True
        save(state_path,state)
        print(json.dumps({'PASS':state['counts'],'created':created,'reused':reused,'api_requests':client.requests,'idempotency_verified':state.get('idempotency_verified',False)}),flush=True)
    finally:
        if client.token:
            try:client.request('POST','auth/logout',{})
            except Exception:print('Logout unavailable; revoke only literacy-dataset-import token if needed.')
        handle.close()

if __name__=='__main__':
    parser=argparse.ArgumentParser();parser.add_argument('--api',required=True);parser.add_argument('--database',required=True);parser.add_argument('--backup-proof',required=True);parser.add_argument('--verify-only',action='store_true')
    args=parser.parse_args()
    try:run(args)
    except (Exception,KeyboardInterrupt) as error:print(f'STOP: {error}',flush=True);raise SystemExit(1)
