"""Promote the user's 21 approvals; stage only C/E/M/X/Y for listening."""
import argparse
from datetime import datetime, timezone
import json
import os
import shutil
import subprocess

from generate_alternative_audio import ROOT, snapshot, unchanged, sha

REJECTED = {'c', 'e', 'm', 'x', 'y'}
APPROVED = set('abcdefghijklmnopqrstuvwxyz') - REJECTED
SOURCE = 'review/letter-endings/20261202T115213022994Z/review.json'
PLANS = {
    'c': [('ce', 'default'), ('ce', 'clear and informative'), ('cé', 'clear and informative')],
    'e': [('e', 'clear and informative'), ('é', 'clear and informative'), ('e', 'calm, factual narration')],
    'm': [('em', 'clear and informative'), ('ém', 'clear and informative'), ('èm', 'default')],
    'x': [('eks', 'clear and informative'), ('éks', 'clear and informative'), ('èks', 'calm, factual narration')],
    'y': [('ye', 'clear and informative'), ('yé', 'calm, factual narration'), ('yè', 'clear and informative')],
}
TARGETS = {'c': 'Ce: konsonan C Indonesia, bukan Se', 'e': 'E tanpa bunyi H di akhir',
           'm': 'Em dengan vokal awal yang jelas', 'x': 'Eks sekali, bukan Ekses',
           'y': 'Ye bulat dan tegas, tanpa vokal panjang atau intonasi bertanya'}


def write(path, value):
    temporary = path.with_suffix('.json.tmp')
    temporary.write_text(json.dumps(value, ensure_ascii=False, indent=2) + '\n', encoding='utf-8')
    os.replace(temporary, path)


def session(suffix):
    return ROOT / 'review/letter-endings' / (datetime.now(timezone.utc).strftime('%Y%m%dT%H%M%S%fZ') + suffix)


def install():
    review_path = ROOT / SOURCE
    review = json.loads(review_path.read_text(encoding='utf-8'))
    entries = {s['id']: s for s in review['samples']}
    if review.get('scope') != 'all-26' or set(entries) != set('abcdefghijklmnopqrstuvwxyz'):
        raise ValueError('Frozen A–Z review package required')
    catalog_path = ROOT / 'assets/audio/alphabet/catalog.json'
    catalog = json.loads(catalog_path.read_text(encoding='utf-8'))
    for key, clip in catalog['clips'].items():
        if sha(ROOT / clip['path']) != clip['sha256']:
            raise ValueError('Production fingerprint mismatch: ' + key)
    for key in APPROVED:
        entry = entries[key]
        for path, digest in [(entry['path'], entry['quality']['sha256']),
                             (entry['rawPath'], entry['rawSha256']), (entry['wavPath'], entry['wavSha256'])]:
            if sha(ROOT / path) != digest:
                raise ValueError('Approved source changed: ' + key)
    folder = session('-approval')
    _, saved = snapshot(folder)
    shutil.copyfile(review_path, folder / 'source-review.json')
    changed = []
    try:
        for key in sorted(APPROVED):
            entry, clip = entries[key], catalog['clips'][key]
            approval = {'decision': 'approved', 'source': 'User A–Z listening review: all except C/E/M/X/Y',
                        'sha256': entry['quality']['sha256'], 'sourceCandidateId': entry['id']}
            if clip['sha256'] != entry['quality']['sha256']:
                target = ROOT / clip['path']
                temporary = target.with_suffix('.mp3.tmp')
                shutil.copyfile(ROOT / entry['path'], temporary)
                os.replace(temporary, target)
                changed.append(key)
            clip.update({'sha256': entry['quality']['sha256'], 'spokenText': entry['input'],
                         'style': entry['style'], 'gainDb': entry['gainDb'], 'quality': entry['quality'],
                         'durationSeconds': entry['quality']['seconds'], 'humanListeningReview': True,
                         'approval': approval, 'reviewSource': entry['path'], 'trimmingApplied': False,
                         'sourceWavPath': entry['rawPath'], 'sourceWavSha256': entry['rawSha256'],
                         'decodedWavPath': entry['wavPath'], 'decodedWavSha256': entry['wavSha256']})
            entry.update(approval=approval, humanListeningReview=True)
        for key in REJECTED:
            entries[key].update(approval={'decision': 'rejected', 'source': 'User listening review; revision required'},
                                humanListeningReview=False)
        for key in REJECTED | {k for k in saved['clips'] if k.endswith('-word')}:
            if sha(ROOT / saved['clips'][key]['path']) != saved['clips'][key]['sha256']:
                raise ValueError('Protected asset changed: ' + key)
        catalog['letterEndingUpdate'] = {'approved': sorted(APPROVED), 'pending': sorted(REJECTED)}
        write(catalog_path, catalog)
        review.update(installedLetterIds=sorted(APPROVED), status='21-approved-installed; five-rejected-await-revision',
                      productionInstalled=True, productionUnchanged=False, unchangedWordCount=26)
        write(review_path, review)
        write(ROOT / 'review/letter-endings/latest.json', review)
    except BaseException:
        for key, clip in saved['clips'].items():
            shutil.copyfile(folder / 'backup' / (key + '.mp3'), ROOT / clip['path'])
        shutil.copyfile(folder / 'backup/catalog.json', catalog_path)
        shutil.copyfile(folder / 'source-review.json', review_path)
        shutil.copyfile(folder / 'source-review.json', ROOT / 'review/letter-endings/latest.json')
        raise
    receipt = {'approved': sorted(APPROVED), 'changed': changed, 'retained': sorted(APPROVED - set(changed)),
               'protected': sorted(REJECTED), 'unchangedWords': 26, 'productionSnapshot': saved,
               'catalogSha256': sha(catalog_path)}
    write(folder / 'receipt.json', receipt)
    print(json.dumps(receipt | {'productionSnapshot': 'backup/ in ' + str(folder)}, indent=2), flush=True)


def generate(resume=False):
    import numpy as np
    import soundfile as sf
    import imageio_ffmpeg
    from libra_tts import LibraTTS
    from audit_alphabet_quality import measure
    from generate_sofia_alphabet import gain_for
    from audit_letter_endings import analyze

    source = json.loads((ROOT / SOURCE).read_text(encoding='utf-8'))
    if resume:
        review = json.loads((ROOT / 'review/letter-endings/revisions-latest.json').read_text(encoding='utf-8'))
        folder = (ROOT / review['samples'][0]['beforePath']).parent.parent
        saved = review['productionSnapshot']
        if review['plans'] != {key: [list(v) for v in variants] for key, variants in PLANS.items()} or not unchanged(saved):
            raise ValueError('Resume refused: plan or production changed')
        catalog = json.loads((ROOT / 'assets/audio/alphabet/catalog.json').read_text(encoding='utf-8'))
    else:
        folder = session('-revisions')
        catalog, saved = snapshot(folder)
        review = {'provider': 'Libra-TTS', 'voice': 'sofia', 'modelLanguage': 'id', 'locale': 'id-ID',
              'modelRevision': source['modelRevision'], 'scope': 'five-revisions', 'samples': [],
              'productionSnapshot': saved, 'productionInstalled': False, 'humanListeningReview': False,
              'criteria': ['Pelafalan sesuai target huruf, diucapkan sekali', 'Tidak ada H, vokal berlebih, atau intonasi bertanya',
                           'Fonem utuh dan artikulasi jelas', 'Jernih, volume konsisten, karakter Sofia tetap natural'],
              'plans': PLANS, 'processing': 'Constant gain only; no trimming, pitch/rate change, denoise or compression',
              'status': 'generating'}

    def save():
        write(folder / 'review.json', review)
        write(folder.parent / 'revisions-latest.json', review)

    save()
    try:
        model = ROOT / '.dart_tool/libra-models/hub/models--Ekam--Libra-TTS/snapshots' / review['modelRevision']
        tts = LibraTTS(model=str(model), backend='onnx', threads=2, batch_size=1)
        if 'id' not in tts.languages or 'sofia' not in tts.voices:
            raise ValueError('Indonesian Sofia unavailable; no fallback')
        for key, variants in PLANS.items():
            for number, (text, style) in enumerate(variants, 1):
                identifier = f'{key}-revision-{number}'
                attempted = next((s for s in review['samples'] if s['id'] == identifier), None)
                if attempted:
                    if not attempted.get('path') and not attempted.get('error'):
                        raw = folder / (identifier + '-raw.wav')
                        attempted.update(rawPath=raw.relative_to(ROOT).as_posix(), rawSha256=sha(raw),
                                         rawQuality=measure(raw), error='Previous attempt rejected by duration check; not regenerated')
                        save()
                    continue
                normalized = tts.front.utterances(text, 'id')
                if normalized != [text]:
                    raise ValueError('Unexpected frontend normalization: ' + identifier)
                entry = {'id': identifier, 'letterId': key, 'label': catalog['clips'][key]['text'],
                         'target': TARGETS[key], 'input': text, 'normalizedInput': normalized, 'style': style,
                         'beforePath': (folder / 'backup' / (key + '.mp3')).relative_to(ROOT).as_posix(),
                         'beforeSha256': saved['clips'][key]['sha256'], 'humanListeningReview': False,
                         'approval': {'decision': 'pending'}, 'trimmingApplied': False}
                review['samples'].append(entry)
                save()
                print('Synthesizing', identifier, repr(text), style, flush=True)
                audio = tts.synthesize(text, voice='sofia', lang='id', seed=0,
                                       **({} if style == 'default' else {'style': style}))
                raw = folder / (identifier + '-raw.wav')
                sf.write(raw, audio, tts.sample_rate, subtype='FLOAT')
                entry.update(rawPath=raw.relative_to(ROOT).as_posix(), rawSha256=sha(raw))
                if not len(audio) or not np.isfinite(audio).all() or np.max(np.abs(audio)) >= 1:
                    raise ValueError('Invalid raw PCM: ' + identifier)
                metrics = measure(raw)
                if not .2 < metrics['seconds'] < 5:
                    entry.update(error='Unexpected duration; excluded from candidate playback', rawQuality=metrics)
                    save()
                    print('Rejected', identifier, metrics['seconds'], 'seconds; no retry', flush=True)
                    continue
                gain = gain_for(metrics)
                mp3, wav = folder / (identifier + '.mp3'), folder / (identifier + '.wav')
                subprocess.run([imageio_ffmpeg.get_ffmpeg_exe(), '-v', 'error', '-y', '-i', str(raw),
                                '-af', f'volume={gain:.4f}dB', '-c:a', 'libmp3lame', '-b:a', '160k', str(mp3)],
                               check=True, capture_output=True)
                subprocess.run([imageio_ffmpeg.get_ffmpeg_exe(), '-v', 'error', '-y', '-i', str(mp3),
                                '-c:a', 'pcm_f32le', str(wav)], check=True, capture_output=True)
                quality = measure(mp3)
                if quality['clippedSamples'] or quality['largeJumps']:
                    raise ValueError('Encoding failed quality checks: ' + identifier)
                entry.update(path=mp3.relative_to(ROOT).as_posix(), quality=quality, gainDb=gain,
                             rawPath=raw.relative_to(ROOT).as_posix(), rawSha256=sha(raw),
                             wavPath=wav.relative_to(ROOT).as_posix(), wavSha256=sha(wav),
                             afterAnalysis=analyze(audio, tts.sample_rate))
                save()
        review['status'] = 'awaiting-listening-approval'
        review.pop('error', None)
    except Exception as error:
        review.update(status='generation-stopped', error={'type': type(error).__name__, 'message': str(error)})
        raise
    finally:
        review['productionUnchanged'] = unchanged(saved)
        save()
        if not review['productionUnchanged']:
            raise ValueError('Production changed during candidate generation')


def plots():
    import matplotlib.pyplot as plt
    from plot_letter_endings import panel
    import imageio_ffmpeg

    latest = ROOT / 'review/letter-endings/revisions-latest.json'
    review = json.loads(latest.read_text(encoding='utf-8'))
    folder = (ROOT / review['samples'][0]['beforePath']).parent.parent
    for key in REJECTED:
        subprocess.run([imageio_ffmpeg.get_ffmpeg_exe(), '-v', 'error', '-y',
                        '-i', str(folder / 'backup' / (key + '.mp3')), '-c:a', 'pcm_f32le',
                        str(folder / ('before-' + key + '.wav'))], check=True, capture_output=True)
    for entry in review['samples']:
        if not entry.get('path'):
            continue
        figure, axes = plt.subplots(2, 2, figsize=(12, 5), layout='constrained')
        panel(axes[:, 0], folder / ('before-' + entry['letterId'] + '.wav'), 'Current production', None)
        panel(axes[:, 1], ROOT / entry['rawPath'], entry['id'] + ': ' + entry['input'], None)
        target = folder / (entry['id'] + '-comparison.png')
        figure.savefig(target, dpi=110)
        plt.close(figure)
        entry.update(plotPath=target.relative_to(ROOT).as_posix(), plotSha256=sha(target))
    write(folder / 'review.json', review)
    write(latest, review)
    print('Wrote', sum(bool(e.get('path')) for e in review['samples']), 'comparison plots; production unchanged')


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--install-approved', action='store_true')
    parser.add_argument('--resume', action='store_true', help='Continue the same bounded plan without retrying attempted inputs')
    parser.add_argument('--plots', action='store_true')
    args = parser.parse_args()
    if args.install_approved:
        install()
    elif args.plots:
        plots()
    else:
        generate(resume=args.resume)
