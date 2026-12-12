import argparse,hashlib,json,os,time,urllib.request,uuid
from pathlib import Path
from import_dataset import Client,matches,save
from validate import validate
ROOT=Path(__file__).resolve().parents[3]

def run(mode,proof_path):
    validate()
    data=json.loads((Path(__file__).parent/'audio_comprehension.json').read_text(encoding='utf8'))
    proof=json.loads(Path(proof_path).read_text())
    assert proof['restore_verified'] and proof['media_verified']
    assert hashlib.sha256(Path(proof['sql']).read_bytes()).hexdigest()==proof['sql_sha256']
    assert hashlib.sha256(Path(proof['media']).read_bytes()).hexdigest()==proof['media_sha256']
    assert json.loads((ROOT/'.runtime/services.json').read_text(encoding='utf-8-sig'))['generation']=='HOLD'
    fingerprint=hashlib.sha256(json.dumps(data,sort_keys=True,ensure_ascii=False).encode()).hexdigest()
    folder=ROOT/'database/private/imports';state_path=folder/f'literacy-audio-{mode}.json'
    handle=state_path.with_suffix('.lock').open('a+b')
    import msvcrt
    handle.seek(0);handle.write(b'0');handle.flush();handle.seek(0);msvcrt.locking(handle.fileno(),msvcrt.LK_NBLCK,1)
    if mode=='main':
        qa=json.loads((folder/'literacy-audio-qa.json').read_text());assert qa['complete'] and qa['idempotency_verified'] and qa['fingerprint']==fingerprint
    state=json.loads(state_path.read_text()) if state_path.exists() else dict(fingerprint=fingerprint,assets={},records={},complete=False,qa=proof['qa'])
    assert state['fingerprint']==fingerprint and state['qa']==proof['qa']
    baseline=json.loads((folder/'literacy-bacatepat.json').read_text())['records']
    client=Client(f'http://127.0.0.1:{8000 if mode=="main" else 8001}/api/v1')
    created=0
    try:
        client.token=client.request('POST','auth/login',dict(username='rina.marlina',password=os.environ['BACATEPAT_IMPORT_PASSWORD'],device_name='literacy-audio-import'))['data']['token']
        owner=client.request('GET','auth/me')['data'];assert owner['id']==900001 and owner['role']=='guru'
        if mode=='qa':
            req=urllib.request.Request(client.base+'/auth/me',headers={'Accept':'application/json','Authorization':'Bearer '+client.token})
            time.sleep(1.3)
            with urllib.request.urlopen(req,timeout=30) as response:assert response.headers.get('X-Bacatepat-QA')==proof['qa'],'Wrong QA server'
        classes={x['id'] for x in client.request('GET','guru/kelas')['data']};assert {900101,900102}<=classes
        for ref in {x['material_ref'] for x in data['items']}:
            m=client.request('GET',f"guru/materi/{baseline[ref]['id']}")['data'];assert m['status']=='draft' and sorted(m['kelas'])==[900101,900102] and m['teacher_id']==900001
        for sha,asset in data['assets'].items():
            content=(ROOT/asset['path']).read_bytes();assert hashlib.sha256(content).hexdigest()==sha
            if sha in state['assets']:
                assert state['assets'][sha].get('id'),'Ambiguous upload: reconcile before retry.'
            else:
                state['assets'][sha]={'pending':True};save(state_path,state)
                boundary='bacatepat'+uuid.uuid4().hex
                body=(f'--{boundary}\r\nContent-Disposition: form-data; name="file"; filename="indonesian-{sha[:12]}.mp3"\r\nContent-Type: audio/mpeg\r\n\r\n').encode()+content+f'\r\n--{boundary}--\r\n'.encode()
                time.sleep(max(0,1.3-(time.monotonic()-client.last)));client.last=time.monotonic()
                req=urllib.request.Request(client.base+'/guru/lampiran',data=body,headers={'Accept':'application/json','Authorization':'Bearer '+client.token,'Content-Type':'multipart/form-data; boundary='+boundary},method='POST')
                with urllib.request.urlopen(req,timeout=40) as response:attachment=json.load(response)['data']['id']
                state['assets'][sha]={'id':attachment};save(state_path,state)
            req=urllib.request.Request(client.base+'/lampiran/'+state['assets'][sha]['id'],headers={'Accept':'application/json','Authorization':'Bearer '+client.token})
            time.sleep(1.3)
            with urllib.request.urlopen(req,timeout=30) as response:assert hashlib.sha256(response.read()).hexdigest()==sha
        inventory=client.inventory('soal')
        for index,item in enumerate(data['items'],1):
            key=item['dataset_id'];p=json.loads(json.dumps(item['payload']));p['materi_id']=baseline[item['material_ref']]['id'];p['penilaian']['audio_id']=state['assets'][item['audio_ref']]['id']
            candidates=[q for q in inventory if q['prompt']==p['pertanyaan']]
            assert len(candidates)<=1,'Ambiguous existing question'
            if candidates:
                row=candidates[0];assert matches(row,p,False),key
            else:
                assert key not in state['records'],'Ambiguous creation; reconcile before retry.'
                state['records'][key]={'pending':True};save(state_path,state)
                row=client.request('POST','guru/soal',p)['data'];created+=1
                row=client.request('GET',f"guru/soal/{row['id']}")['data']
            assert row['review_status']=='draft' and row['teacher_id']==900001
            state['records'][key]={'id':row['id']};save(state_path,state)
            if index%10==0:print(mode,index,'checked',flush=True)
        refreshed={q['id']:q for q in client.inventory('soal')}
        for item in data['items']:
            p=json.loads(json.dumps(item['payload']));p['materi_id']=baseline[item['material_ref']]['id'];p['penilaian']['audio_id']=state['assets'][item['audio_ref']]['id']
            assert matches(refreshed[state['records'][item['dataset_id']]['id']],p,False)
        state.update(complete=True,idempotency_verified=created==0);save(state_path,state)
        print(json.dumps(dict(mode=mode,created=created,verified=len(data['items']),audio=len(state['assets']),idempotency=created==0)),flush=True)
    finally:
        if client.token:client.request('POST','auth/logout',{})
        handle.close()

if __name__=='__main__':
    p=argparse.ArgumentParser();p.add_argument('mode',choices=['qa','main']);p.add_argument('--backup-proof',required=True);a=p.parse_args();run(a.mode,a.backup_proof)
