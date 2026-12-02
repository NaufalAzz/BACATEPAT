"""Install the five exact WAV sources selected by the user's listening review."""
import json
import os
import shutil
import subprocess

import imageio_ffmpeg

from audit_alphabet_quality import measure
from generate_alternative_audio import ROOT, sha, snapshot, unchanged
from revise_letter_pronunciation import session, write

CHOICES = {'c': ('c-revision-1', 'wavPath', 'wavSha256'),
           'e': ('e-revision-1', 'rawPath', 'rawSha256'),
           'm': ('m-revision-2', 'wavPath', 'wavSha256'),
           'x': ('x-revision-2', 'wavPath', 'wavSha256'),
           'y': ('y-revision-1', 'wavPath', 'wavSha256')}


def install():
    revision_path = ROOT / 'review/letter-endings/revisions-latest.json'
    revision = json.loads(revision_path.read_text(encoding='utf-8'))
    if revision.get('productionInstalled') or not unchanged(revision['productionSnapshot']):
        raise ValueError('Production differs from reviewed snapshot or installation already completed')
    entries = {e['id']: e for e in revision['samples']}
    for key, (identifier, field, digest) in CHOICES.items():
        entry = entries[identifier]
        if entry['letterId'] != key or entry.get('error') or sha(ROOT / entry[field]) != entry[digest]:
            raise ValueError('Selected WAV changed or unavailable: ' + key)
    folder = session('-final-install')
    catalog, saved = snapshot(folder)
    catalog_path = ROOT / 'assets/audio/alphabet/catalog.json'
    review_path = ROOT / 'review/letter-endings/latest.json'
    old_review = review_path.read_bytes()
    old_revision = revision_path.read_bytes()
    review = json.loads(old_review)
    report = {'provider': 'Libra-TTS', 'voice': 'sofia', 'productionSnapshot': saved,
              'productionInstalled': False, 'humanListeningReview': True, 'samples': [],
              'processing': 'MP3 encoded from the exact approved WAV; constant gain only for E; no synthesis, trimming, pitch or rate changes'}
    for key, (identifier, field, digest) in CHOICES.items():
        entry = entries[identifier]
        gain = entry['gainDb'] if key == 'e' else 0
        mp3, wav = folder / (key + '.mp3'), folder / (key + '.wav')
        command = [imageio_ffmpeg.get_ffmpeg_exe(), '-v', 'error', '-y', '-i', str(ROOT / entry[field])]
        if gain:
            command += ['-af', f'volume={gain:.4f}dB']
        subprocess.run(command + ['-c:a', 'libmp3lame', '-b:a', '160k', str(mp3)], check=True, capture_output=True)
        subprocess.run([imageio_ffmpeg.get_ffmpeg_exe(), '-v', 'error', '-y', '-i', str(mp3),
                        '-c:a', 'pcm_f32le', str(wav)], check=True, capture_output=True)
        q = measure(mp3)
        if q['clippedSamples'] or q['largeJumps'] or not .2 < q['seconds'] < 5:
            raise ValueError('Encoded file failed quality checks: ' + key)
        approval = {'decision': 'approved', 'source': 'Explicit user listening selection of WAV variant',
                    'sourceCandidateId': identifier, 'sourceFormat': field,
                    'sourceSha256': entry[digest], 'sha256': q['sha256']}
        report['samples'].append({'id': key, 'letterId': key, 'selectedCandidateId': identifier,
                                  'selectedSourcePath': entry[field], 'selectedSourceSha256': entry[digest],
                                  'path': catalog['clips'][key]['path'], 'quality': q, 'gainDb': gain,
                                  'wavPath': wav.relative_to(ROOT).as_posix(), 'wavSha256': sha(wav),
                                  'beforePath': (folder / 'backup' / (key + '.mp3')).relative_to(ROOT).as_posix(),
                                  'beforeSha256': saved['clips'][key]['sha256'], 'approval': approval})
    try:
        for sample in report['samples']:
            key = sample['id']
            entry = entries[sample['selectedCandidateId']]
            target = ROOT / sample['path']
            temporary = target.with_suffix('.mp3.tmp')
            shutil.copyfile(folder / (key + '.mp3'), temporary)
            os.replace(temporary, target)
            catalog['clips'][key].update(sha256=sample['quality']['sha256'], quality=sample['quality'],
                                        spokenText=entry['input'], style=entry['style'], gainDb=sample['gainDb'],
                                        durationSeconds=sample['quality']['seconds'], humanListeningReview=True,
                                        approval=sample['approval'], reviewSource=sample['selectedSourcePath'],
                                        sourceWavPath=sample['selectedSourcePath'], sourceWavSha256=sample['selectedSourceSha256'],
                                        decodedWavPath=sample['wavPath'], decodedWavSha256=sample['wavSha256'], trimmingApplied=False)
            entry.update(approval=sample['approval'], humanListeningReview=True,
                         installedPath=sample['path'], installedSha256=sample['quality']['sha256'],
                         selectedSourcePath=sample['selectedSourcePath'], productionWavPath=sample['wavPath'],
                         productionWavSha256=sample['wavSha256'])
            old_entry = next(e for e in review['samples'] if e['id'] == key)
            old_entry.update(input=entry['input'], style=entry['style'], path=sample['path'], quality=sample['quality'],
                             normalizedInput=entry['normalizedInput'], reason='User-selected WAV source; no regeneration',
                             wavPath=sample['wavPath'], wavSha256=sample['wavSha256'], rawPath=sample['selectedSourcePath'],
                             rawSha256=sample['selectedSourceSha256'], gainDb=sample['gainDb'],
                             afterAnalysis=entry['afterAnalysis'], approval=sample['approval'], humanListeningReview=True)
            old_entry.pop('plotPath', None)
            old_entry.pop('plotSha256', None)
            old_entry.pop('reviewFlags', None)
        for key, old in saved['clips'].items():
            if key not in CHOICES and (sha(ROOT / old['path']) != old['sha256'] or catalog['clips'][key] != json.loads((folder / 'backup/catalog.json').read_text(encoding='utf-8'))['clips'][key]):
                raise ValueError('Protected audio or metadata changed: ' + key)
        catalog['letterEndingUpdate'] = {'approved': list('abcdefghijklmnopqrstuvwxyz'), 'pending': []}
        write(catalog_path, catalog)
        review.update(installedLetterIds=list('abcdefghijklmnopqrstuvwxyz'), status='all-26-approved-installed', humanListeningReview=True)
        revision.update(status='selected-five-approved-installed', productionInstalled=True,
                        productionUnchanged=False, installedCandidateIds=[s['selectedCandidateId'] for s in report['samples']])
        write(review_path, review)
        write(revision_path, revision)
    except BaseException:
        for key, old in saved['clips'].items():
            shutil.copyfile(folder / 'backup' / (key + '.mp3'), ROOT / old['path'])
        shutil.copyfile(folder / 'backup/catalog.json', catalog_path)
        review_path.write_bytes(old_review)
        revision_path.write_bytes(old_revision)
        raise
    report.update(productionInstalled=True, protectedClipCount=47, catalogSha256=sha(catalog_path))
    write(folder / 'receipt.json', report)
    write(ROOT / 'review/letter-endings/final-install-latest.json', report)
    print('Installed C1 candidate WAV, E1 raw WAV, M2/X2/Y1 candidate WAV; 47 clips and metadata unchanged.')
    print('Backup and receipt:', folder)


if __name__ == '__main__':
    install()
