"""Actual browser playback checks, not a pronunciation/naturalness assessment."""
import json
import time


def check_alternative(name, root, evaluate, click, layout, production=False, endings=False, revisions=False, final=False):
    for _ in range(100):
        if evaluate('window.alternativeReviewReady') == 7: break
        time.sleep(.1)
    assert evaluate('window.alternativeReviewReady') == 7, 'Seven alternative samples not ready'
    review = json.loads((root / 'review/alternative-audio/latest.json').read_text(encoding='utf-8'))
    if final:
        review = json.loads((root / 'review/letter-endings/final-install-latest.json').read_text(encoding='utf-8'))
        assert review['productionInstalled'] and len(review['samples']) == 5
    if revisions:
        review = json.loads((root / 'review/letter-endings/revisions-latest.json').read_text(encoding='utf-8'))
        assert review['productionUnchanged'] and not review['productionInstalled']
        assert {e['letterId'] for e in review['samples']} == {'c', 'e', 'm', 'x', 'y'}
        assert all(sum(e['letterId'] == key for e in review['samples']) <= 3 for key in {'c', 'e', 'm', 'x', 'y'})
        review['samples'] = [e for e in review['samples'] if e.get('path')]
        for _ in range(100):
            if evaluate('window.letterRevisionReviewReady') == len(review['samples']): break
            time.sleep(.1)
        assert evaluate('window.letterRevisionReviewReady') == len(review['samples'])
        assert evaluate('document.querySelector("#revisions").compareDocumentPosition(document.querySelector("#endings"))&Node.DOCUMENT_POSITION_FOLLOWING')
        assert evaluate('Array.from(document.querySelectorAll("#revisions>h3"),e=>e.textContent)') == ['C','E','M','X','Y']
    if endings:
        review = json.loads((root / 'review/letter-endings/latest.json').read_text(encoding='utf-8'))
        for _ in range(100):
            if evaluate('window.letterEndingReviewReady') == len(review['samples']): break
            time.sleep(.1)
        assert evaluate('window.letterEndingReviewReady') == len(review['samples'])
        expected = set(map(chr, range(97, 123))) if review.get('scope') == 'all-26' else {'a','b','h','k','w','h-clear'}
        assert {entry['id'] for entry in review['samples']} == expected
    if production:
        shipped = json.loads((root / 'review/sofia-production/latest.json').read_text(encoding='utf-8'))
        review = {'provider': shipped['provider'], 'voice': shipped['voice'],
                  'samples': [dict(clip, id=key) for key, clip in shipped['clips'].items()]}
        assert len(review['samples']) == 52 and shipped['productionInstalled']
    plays = []
    for entry in review['samples']:
        kinds = ['path'] if revisions else (['beforePath', 'path'] if endings and review.get('scope') == 'all-26' else (['beforePath', 'beforeRawPath', 'path', 'wavPath', 'rawPath'] if endings else (['path'] if production else ['path', 'wavPath'])))
        for kind in kinds:
            for mode in ['direct', 'app']:
                before = evaluate('reviewState.ends')
                click(f'[data-mode="{mode}"][data-path="{entry[kind]}"]')
                for _ in range(100):
                    state = evaluate('reviewState')
                    assert not state['errors'], state
                    if state['ends'] > before and state['state'] == 'idle': break
                    time.sleep(.1)
                assert state['ends'] > before, state
                plays.append({'id': entry['id'], 'format': kind, 'mode': mode, 'completed': True})
    if revisions:
        catalog = json.loads((root / 'assets/audio/alphabet/catalog.json').read_text(encoding='utf-8'))
        for key in sorted(set(catalog['letterEndingUpdate']['approved']) - {'a','b','h','k','w'}):
            path = catalog['clips'][key]['path']
            before = evaluate('reviewState.ends')
            click(f'#clips [data-mode="app"][data-path="{path}"]')
            for _ in range(100):
                state = evaluate('reviewState')
                assert not state['errors'], state
                if state['ends'] > before and state['state'] == 'idle': break
                time.sleep(.1)
            assert state['ends'] > before, state
            assert evaluate('reviewState.revision') == catalog['clips'][key]['sha256']
            plays.append({'id': key, 'format': 'installed-production', 'mode': 'app', 'completed': True})
    path = review['samples'][0]['path']
    selector = f'[data-mode="app"][data-path="{path}"]'
    for _ in range(6): click(selector)
    click('#stop')
    time.sleep(.2)
    assert evaluate('frame.contentWindow.reviewMedia.every(a=>a.paused)&&audio.paused')
    assert evaluate('frame.contentWindow.reviewMaxActive') == 1
    evaluate('frame.contentWindow.reviewRace(' + json.dumps(path) + ',' + json.dumps(review['samples'][1]['path']) + ')')
    assert evaluate('frame.contentWindow.reviewMaxActive') == 1
    click('#stop')
    starts = evaluate('reviewState.starts')
    evaluate(f'window.savedRevision=revisions.get({json.dumps(path)});revisions.set({json.dumps(path)},"0".repeat(64))')
    click(selector)
    for _ in range(40):
        if evaluate('reviewState.state') == 'error': break
        time.sleep(.1)
    assert evaluate('reviewState.errors.some(e=>e.includes("Hash tidak cocok"))&&reviewState.state==="error"')
    assert evaluate('reviewState.starts') == starts
    evaluate(f'revisions.set({json.dumps(path)},savedRevision);reviewState.errors=[]')
    click('#stop')
    # Approval must not be recorded without a named listener and confirmations.
    host = '#revisions' if revisions else ('#endings' if endings else '#alternative')
    if not final:
        evaluate(f'document.querySelector("{host} select").value="approved"')
        click(f'{host} .clip .row button')
        assert evaluate('reviewState.state==="error"&&reviewState.errors.some(e=>e.includes("peninjau"))')
        evaluate(f'document.querySelector("{host} select").value="pending";reviewState.errors=[]')
    click('#stop')
    manifest = '/review/letter-endings/revisions-latest.json' if revisions else ('/review/letter-endings/latest.json' if endings else ('/review/sofia-production/latest.json' if production else '/review/alternative-audio/latest.json'))
    if final: manifest = '/review/letter-endings/final-install-latest.json'
    setup = 'review.samples=Object.entries(review.clips).map(([id,c])=>({...c,id}));' if production else 'review.samples=review.samples.filter(e=>e.path);'
    decoder = evaluate('''(async()=>{
      const review=await fetch(''' + json.dumps(manifest) + ''').then(r=>r.json());
      ''' + setup + '''
      const ctx=new OfflineAudioContext(1,1,24000), out={};
      for(const entry of review.samples)for(const field of ['path','wavPath']){
        const buffer=await ctx.decodeAudioData(await fetch('/'+entry[field],{cache:'no-store'}).then(r=>r.arrayBuffer()));
        const pcm=buffer.getChannelData(0);let sum=0,peak=0;
        for(const x of pcm){if(!Number.isFinite(x))throw Error('nonfinite');sum+=x*x;peak=Math.max(peak,Math.abs(x));}
        out[entry.id+'-'+field]={seconds:buffer.duration,peak,rmsDbfs:20*Math.log10(Math.sqrt(sum/pcm.length))};
      }return out;
    })()''')
    assert len(decoder) == len(review['samples']) * 2
    for entry in review['samples']:
        decoded = decoder[entry['id'] + '-path']
        assert .15 < decoded['seconds'] < 12 and decoded['peak'] < .99975, decoded
        assert abs(decoded['rmsDbfs'] - entry['quality']['rmsDbfs']) < 1, decoded
    click(selector)
    for _ in range(50):
        if evaluate('reviewState.state') == 'playing': break
        time.sleep(.05)
    assert evaluate('reviewState.state') == 'playing'
    media = evaluate('frame.contentWindow.reviewMedia.filter(a=>a.src).map(a=>({src:a.src,rate:a.playbackRate,volume:a.volume}))')
    assert all(item['rate'] == 1 and item['volume'] == 1 and '?v=' in item['src'] for item in media), media
    evaluate('frame.contentWindow.dispatchEvent(new Event("pagehide"))')
    time.sleep(.2)
    assert evaluate('frame.contentWindow.reviewMedia.every(a=>a.paused)&&audio.paused')
    result = {'provider': review['provider'], 'voice': review['voice'], 'plays': plays,
              'decoder': decoder, 'maximumConcurrent': evaluate('frame.contentWindow.reviewMaxActive'),
              'rapidReplayStopped': True, 'mismatchedHashRejected': True, 'pageExitCleanup': True,
              'approvalWithoutListenerRejected': None if final else True, 'productionMedia': media,
              'reviewLayoutNoOverflow': layout, 'humanListeningReview': False}
    prefix = 'letter-revisions' if revisions else ('letter-endings' if endings else ('sofia-production' if production else 'alternative'))
    if final: prefix = 'final-letters'
    (root / f'review/{prefix}-{name}.json').write_text(json.dumps(result, indent=2) + '\n')
    print(name, len(plays), 'plays;', len(decoder), 'decodes; replay/stop/concurrency/hash/approval/page-exit checks passed.', flush=True)
