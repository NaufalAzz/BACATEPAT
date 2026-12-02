"""Stage A–Z and install only fingerprint-specific approvals; words are immutable."""
import argparse
from datetime import datetime, timezone
import json
import os
from pathlib import Path
import shutil
import subprocess

import numpy as np
import soundfile as sf
import imageio_ffmpeg

from audit_letter_endings import analyze
from audit_alphabet_quality import measure
from generate_alternative_audio import ROOT, snapshot, unchanged, sha
from generate_sofia_alphabet import gain_for

ORIGINAL = ROOT / 'review/letter-endings/20261202T113631463303Z/review.json'
APPROVED = {'a': 'a', 'b': 'b', 'h': 'h-clear', 'k': 'k', 'w': 'w'}
FINAL_FRICATIVE = {'f', 's', 'x'}
FINAL_SONORANT = {'l', 'm', 'n', 'r'}


def plan(key):
    if key == 'h':
        return 'clear and informative', 'Explicitly approved H articulation instruction'
    if key in FINAL_FRICATIVE:
        return 'default', 'Preserve legitimate final fricative; never minimize unvoiced duration as a quality target'
    if key == 'z':
        return 'default', 'Preserve final /t/ release; no tail trimming'
    if key in FINAL_SONORANT:
        return 'default', 'Preserve final sonorant and its natural release; no voicing-based cutting'
    return 'default', 'Punctuation-only candidate based on approved vowel-final samples; listening still required'


def save(review, folder):
    data = json.dumps(review, ensure_ascii=False, indent=2) + '\n'
    (folder / 'review.json').write_text(data, encoding='utf-8')
    (folder.parent / 'latest.json').write_text(data, encoding='utf-8')


def stage():
    from libra_tts import LibraTTS
    original = json.loads(ORIGINAL.read_text(encoding='utf-8'))
    selected = {s['id']: s for s in original['samples']}
    production = json.loads((ROOT / 'review/sofia-production/latest.json').read_text(encoding='utf-8'))
    audit = json.loads((ROOT / 'review/letter-endings/audit.json').read_text())
    folder = ROOT / 'review/letter-endings' / datetime.now(timezone.utc).strftime('%Y%m%dT%H%M%S%fZ')
    catalog, before = snapshot(folder)
    review = {k: original[k] for k in ('provider', 'voice', 'modelRevision', 'locale', 'modelLanguage', 'criteria')}
    review.update({'status': 'generating', 'scope': 'all-26', 'productionSnapshot': before,
                   'productionInstalled': False, 'installedLetterIds': [], 'samples': [],
                   'humanListeningReview': False})
    save(review, folder)
    try:
        model = ROOT / '.dart_tool/libra-models/hub/models--Ekam--Libra-TTS/snapshots' / original['modelRevision']
        tts = LibraTTS(model=str(model), backend='onnx', threads=2, batch_size=1)
        for key in map(chr, range(97, 123)):
            style, reason = plan(key)
            previous = production['clips'][key]
            text = previous['spokenText'].removesuffix('.')
            if key in APPROVED:
                source = selected[APPROVED[key]]
                if source['input'] != text or source['style'] != style:
                    raise ValueError('Approved configuration mismatch: ' + key)
                entry = dict(source)
                for field, suffix, digest in [('path', '.mp3', source['quality']['sha256']),
                                               ('wavPath', '.wav', source['wavSha256']),
                                               ('rawPath', '-raw.wav', source['rawSha256'])]:
                    source_path = ROOT / source[field]
                    if sha(source_path) != digest:
                        raise ValueError('Approved candidate changed: ' + key)
                    target = folder / (key + suffix)
                    shutil.copyfile(source_path, target)
                    entry[field] = target.relative_to(ROOT).as_posix()
                entry['id'] = entry['letterId'] = key
                entry['approval'] = {'decision': 'approved', 'source': 'Explicit user instruction; H clear and informative confirmed',
                                     'sha256': source['quality']['sha256'], 'sourceCandidateId': source['id']}
                entry['humanListeningReview'] = True
            else:
                if tts.front.utterances(text, 'id') != [text]:
                    raise ValueError('Frontend unexpectedly changed pronunciation: ' + key)
                audio = tts.synthesize(text, voice='sofia', lang='id', seed=0)
                if not len(audio) or not np.isfinite(audio).all() or np.max(np.abs(audio)) >= 1:
                    raise ValueError('Invalid model output: ' + key)
                raw = folder / (key + '-raw.wav')
                sf.write(raw, audio, tts.sample_rate, subtype='FLOAT')
                metrics = measure(raw)
                if not .2 < metrics['seconds'] < 5:
                    raise ValueError('Unexpected duration: ' + key)
                gain = gain_for(metrics)
                mp3, wav = folder / (key + '.mp3'), folder / (key + '.wav')
                subprocess.run([imageio_ffmpeg.get_ffmpeg_exe(), '-v', 'error', '-y', '-i', str(raw),
                                '-af', f'volume={gain:.4f}dB', '-c:a', 'libmp3lame', '-b:a', '160k', str(mp3)],
                               check=True, capture_output=True)
                subprocess.run([imageio_ffmpeg.get_ffmpeg_exe(), '-v', 'error', '-y', '-i', str(mp3),
                                '-c:a', 'pcm_f32le', str(wav)], check=True, capture_output=True)
                quality = measure(mp3)
                if quality['clippedSamples'] or quality['largeJumps']:
                    raise ValueError('Encoded candidate failed quality checks: ' + key)
                entry = {'id': key, 'letterId': key, 'label': catalog['clips'][key]['text'],
                         'input': text, 'normalizedInput': [text], 'originalInput': previous['spokenText'],
                         'originalNormalizedInput': [previous['spokenText']], 'style': style,
                         'path': mp3.relative_to(ROOT).as_posix(), 'wavPath': wav.relative_to(ROOT).as_posix(),
                         'wavSha256': sha(wav), 'rawPath': raw.relative_to(ROOT).as_posix(), 'rawSha256': sha(raw),
                         'quality': quality, 'gainDb': gain, 'afterAnalysis': analyze(audio, tts.sample_rate),
                         'trimmingApplied': False, 'approval': {'decision': 'pending'}, 'humanListeningReview': False}
            entry.update({'reason': reason, 'beforePath': (folder / 'backup' / (key + '.mp3')).relative_to(ROOT).as_posix(),
                          'beforeSha256': before['clips'][key]['sha256'], 'beforeRawPath': previous['rawWavPath'],
                          'beforeRawSha256': previous['rawWavSha256'], 'beforeAnalysis': audit['letters'][key]['raw']})
            entry['reviewFlags'] = []
            if key not in FINAL_FRICATIVE | FINAL_SONORANT | {'z'} and entry['afterAnalysis']['unvoicedTailSeconds'] > entry['beforeAnalysis']['unvoicedTailSeconds']:
                entry['reviewFlags'].append('nonperiodic-tail-increased; do not infer better pronunciation')
            review['samples'].append(entry)
            save(review, folder)
            print(key, entry['approval']['decision'], reason, flush=True)
        review['status'] = 'awaiting-letter-approvals'
    except Exception as error:
        review['status'] = 'generation-stopped'
        review['error'] = {'type': type(error).__name__, 'message': str(error)}
        raise
    finally:
        review['productionUnchanged'] = unchanged(before)
        save(review, folder)
        if not review['productionUnchanged']:
            raise ValueError('Production changed while staging')


def install_approved():
    latest = ROOT / 'review/letter-endings/latest.json'
    review = json.loads(latest.read_text(encoding='utf-8'))
    if review.get('scope') != 'all-26' or {s['id'] for s in review['samples']} != set(map(chr, range(97, 123))):
        raise ValueError('Complete A–Z review package required')
    folder = (ROOT / review['samples'][0]['path']).parent
    catalog_path = ROOT / 'assets/audio/alphabet/catalog.json'
    catalog = json.loads(catalog_path.read_text(encoding='utf-8'))
    if not unchanged(review['productionSnapshot']):
        raise ValueError('Production changed since backup; install refused')
    approved = [s for s in review['samples'] if s['approval'].get('decision') == 'approved']
    original = json.loads(ORIGINAL.read_text(encoding='utf-8'))
    approved_sources = {s['id']: s for s in original['samples']}
    if not approved:
        raise ValueError('No approved candidates')
    for entry in approved:
        if (entry['id'] not in APPROVED or entry['approval'].get('sha256') != entry['quality']['sha256']
                or sha(ROOT / entry['path']) != entry['quality']['sha256']):
            raise ValueError('Unrecognized or changed approval: ' + entry['id'])
        reference = approved_sources[APPROVED[entry['id']]]
        if entry['quality']['sha256'] != reference['quality']['sha256'] or entry['style'] != reference['style']:
            raise ValueError('Candidate differs from the explicitly approved version: ' + entry['id'])
    try:
        for entry in approved:
            key = entry['id']
            clip = catalog['clips'][key]
            target = ROOT / clip['path']
            temporary = target.with_suffix('.mp3.tmp')
            shutil.copyfile(ROOT / entry['path'], temporary)
            os.replace(temporary, target)
            clip.update({'sha256': entry['quality']['sha256'], 'spokenText': entry['input'],
                         'style': entry['style'], 'gainDb': entry['gainDb'], 'quality': entry['quality'],
                         'durationSeconds': entry['quality']['seconds'], 'humanListeningReview': True,
                         'approval': entry['approval'], 'reviewSource': entry['path'], 'trimmingApplied': False})
            clip.update({'sourceWavPath': entry['rawPath'], 'sourceWavSha256': entry['rawSha256'],
                         'decodedWavPath': entry['wavPath'], 'decodedWavSha256': entry['wavSha256']})
        for key, old in review['productionSnapshot']['clips'].items():
            if key.endswith('-word') and sha(ROOT / old['path']) != old['sha256']:
                raise ValueError('Word asset changed unexpectedly')
        catalog['letterEndingUpdate'] = {'approved': [s['id'] for s in approved],
                                         'pending': [s['id'] for s in review['samples'] if s not in approved]}
        temporary = catalog_path.with_suffix('.json.tmp')
        temporary.write_text(json.dumps(catalog, ensure_ascii=False, indent=2) + '\n', encoding='utf-8')
        os.replace(temporary, catalog_path)
    except BaseException:
        for entry in approved:
            shutil.copyfile(folder / 'backup' / (entry['id'] + '.mp3'), ROOT / catalog['clips'][entry['id']]['path'])
        shutil.copyfile(folder / 'backup/catalog.json', catalog_path)
        raise
    review['productionInstalled'] = True
    review['productionUnchanged'] = False
    review['unchangedWordCount'] = 26
    review['installedLetterIds'] = [s['id'] for s in approved]
    review['status'] = 'approved-installed; remaining-letters-await-review'
    save(review, folder)
    print('Installed approved letters:', ', '.join(review['installedLetterIds']), '; words unchanged.')


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--install-approved', action='store_true')
    args = parser.parse_args()
    install_approved() if args.install_approved else stage()
