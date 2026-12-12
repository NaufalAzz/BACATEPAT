import json,hashlib,re
from pathlib import Path
ROOT=Path(__file__).parent
FILES=['materials','multiple_choice','short_answer','essay','oral_reading','audio_comprehension','word_arrangement','matching','true_false']
TYPES=dict(zip(FILES[1:],['pilihan_ganda','jawaban_singkat','esai','baca_lisan','pemahaman_audio','susun_kata','menjodohkan','benar_salah']))
CLASSES=[900101,900102]
def canonical(value):return json.dumps(value,ensure_ascii=False,sort_keys=True,separators=(',',':'))
def digest(value):return hashlib.sha256(canonical(value).encode()).hexdigest()
def load(include_audio=True):return {name:json.loads((ROOT/(name+'.json')).read_text(encoding='utf8'))['items'] if include_audio or name!='audio_comprehension' else [] for name in FILES}
def validate(include_audio=True):
    data=load(include_audio);ids=set();sources={s['id']:s for s in json.loads((ROOT/'sources.json').read_text(encoding='utf8'))['sources']}
    audio=json.loads((ROOT/'audio_comprehension.json').read_text(encoding='utf8')).get('assets',{})
    materials={x['dataset_id']:x for x in data['materials']}
    for name,items in data.items():
        texts=set()
        for item in items:
            key=item['dataset_id'];assert key not in ids,key;ids.add(key)
            p=item['payload'];assert p['aspek'] in ['huruf','suku_kata','kata','kalimat'],key
            assert p['tingkat_kesulitan'] in [1,2,3],key
            assert all(s in sources and sources[s]['status']=='verified' for s in item['source_ids']),key
            text=p.get('judul',p.get('pertanyaan'));assert text and text not in texts,key;texts.add(text)
            assert '\ufffd' not in canonical(p),key
            if name=='materials':
                assert p['status']=='draft' and p['kelas']==CLASSES,key
                assert len(p['judul'])<=150 and p['tujuan'] and p['blok'],key
                for b in p['blok']:
                    assert b['jenis'] in ['text','youtube'],key
                    if b['jenis']=='text':assert b['teks'].strip() and len(b['teks'])<=30000,key
                    else:assert re.fullmatch(r'https://www.youtube-nocookie.com/embed/[\w-]{11}',b['url']),key
                continue
            assert p['tipe']==TYPES[name] and p['penggunaan']=='latihan',key
            assert item['material_ref'] in materials,key
            m=materials[item['material_ref']]['payload']
            assert (p['aspek'],p['tingkat_kesulitan'])==(m['aspek'],m['tingkat_kesulitan']),key
            a=p.get('penilaian',{})
            if name in ['multiple_choice','audio_comprehension']:
                opts=p['opsi_jawaban'];assert 2<=len(opts)<=10 and len(set(opts))==len(opts),key
                assert p['kunci_jawaban'] in opts and max(map(len,opts))<=500,key
                if name=='audio_comprehension':
                    clip=audio[item['audio_ref']]
                    normalize=lambda s:re.sub('[^a-z0-9]','',s.lower())
                    assert clip['language']=='id' and clip['language_probability']>=.95 and normalize(clip['expected'])==normalize(clip['transcript']),key
                    assert clip['duration']>=3 and all(s['avg_logprob']>=-.5 and s['no_speech_prob']<.6 for s in clip['segments']),key
                    assert hashlib.sha256((ROOT.parents[2]/clip['path']).read_bytes()).hexdigest()==item['audio_ref'],key
            elif name=='true_false':assert p['kunci_jawaban'] in ['Benar','Salah'] and p['umpan_balik'],key
            elif name=='essay':
                assert a['rubrik'] and a['contoh_jawaban'],key
                assert sum(map(int,re.findall(r'\((\d+)\)',a['rubrik'])))==100,key
            elif name=='oral_reading':assert 0<len(p['teks_target'])<=500 and a['rubrik'],key
            elif name in ['short_answer','word_arrangement']:
                assert a['jawaban'] and len(set(x.casefold().strip() for x in a['jawaban']))==len(a['jawaban']),key
                if name=='word_arrangement':
                    words=a['jawaban'][0].split();assert len(words)>=2 and words!=sorted(words),key
            elif name=='matching':
                pairs=a['pasangan'];assert 2<=len(pairs)<=10,key
                for k in ['kiri','kanan']:assert len(set(pair[k] for pair in pairs))==len(pairs),key
    assert len(data['multiple_choice'])==100
    assert all(len(data[f])==40 for f in FILES[2:] if f!='audio_comprehension')
    assert sum(x['payload']['kunci_jawaban']=='Benar' for x in data['true_false'])==20
    return data
if __name__=='__main__':
    data=validate();print(json.dumps({'PASS':{k:len(v) for k,v in data.items()},'dataset_sha256':digest(data)}))
