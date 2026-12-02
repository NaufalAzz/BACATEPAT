"""Generate and optionally install 52 Sofia clips after the approved sample review."""
import argparse
from datetime import datetime, timezone
import importlib.metadata
import json
import os
from pathlib import Path
import shutil
import subprocess

from generate_alternative_audio import ROOT, MODEL, VOICE, sha, snapshot, unchanged

LETTER_INPUTS = 'a bé cé dé é ef gé ha i jé ka el em en o pé ki er es té u vé wé eks yé zet'.split()
APPROVED = ROOT / 'review/alternative-audio/20261202T110433896721Z/review.json'


def inputs(catalog):
    expected = {chr(97 + i) + suffix for i in range(26) for suffix in ('', '-word')}
    if set(catalog['clips']) != expected:
        raise ValueError('Expected exactly 26 letters and 26 words')
    return {key: ((LETTER_INPUTS[ord(key[0]) - 97] if '-word' not in key else clip['text']) + '.')
            for key, clip in catalog['clips'].items()}


def gain_for(quality):
    # A constant gain aligns speech energy without changing articulation or dynamics.
    return min(6, max(-6, -21 - quality['activeRmsDbfs']), -3 - quality['peakDbfs'])


def install(folder, report, catalog):
    if not unchanged(report['productionSnapshot']):
        raise RuntimeError('Production changed since backup; installation refused')
    if set(report['clips']) != set(catalog['clips']):
        raise ValueError('Incomplete package; installation refused')
    for key, clip in report['clips'].items():
        if sha(ROOT / clip['stagedPath']) != clip['sha256']:
            raise ValueError('Staged checksum mismatch: ' + key)
    approved_ids = {clip['id'] for clip in report['approvedSamples']['samples']}
    updated = dict(catalog)
    updated.update({'voice': VOICE, 'provider': 'Libra-TTS', 'model': MODEL,
                    'modelRevision': report['modelRevision'], 'modelLanguage': 'id',
                    'locale': 'id-ID', 'gender': 'Female', 'rate': '+0%', 'pitch': 'default',
                    'generator': 'libra-tts ' + report['generatorVersion'],
                    'source': 'https://huggingface.co/Ekam/Libra-TTS',
                    'license': 'Apache-2.0 model/code; see DISTRIBUTION.md for voice/output scope',
                    'reviewedLetters': sorted(key for key in approved_ids if '-word' not in key),
                    'humanListeningReview': False,
                    'sampleApproval': {'source': 'Explicit user approval in this conversation',
                                       'ids': sorted(approved_ids), 'fullPackageReviewed': False},
                    'clips': {key: {k: v for k, v in clip.items() if k not in ('stagedPath', 'rawWavPath')}
                              for key, clip in report['clips'].items()}})
    try:
        for key, clip in report['clips'].items():
            destination = ROOT / clip['path']
            temporary = destination.with_suffix('.mp3.tmp')
            shutil.copyfile(ROOT / clip['stagedPath'], temporary)
            os.replace(temporary, destination)
        destination = ROOT / 'assets/audio/alphabet/catalog.json'
        temporary = destination.with_suffix('.json.tmp')
        temporary.write_text(json.dumps(updated, ensure_ascii=False, indent=2) + '\n', encoding='utf-8')
        os.replace(temporary, destination)
    except BaseException:
        for key, clip in report['productionSnapshot']['clips'].items():
            shutil.copyfile(folder / 'backup' / (key + '.mp3'), ROOT / clip['path'])
        shutil.copyfile(folder / 'backup/catalog.json', ROOT / 'assets/audio/alphabet/catalog.json')
        raise
    report['productionInstalled'] = True


def generate(do_install=False):
    os.environ.setdefault('HF_HOME', str(ROOT / '.dart_tool/libra-models'))
    os.environ.setdefault('HF_HUB_DISABLE_TELEMETRY', '1')
    import numpy as np
    import soundfile as sf
    import imageio_ffmpeg
    from libra_tts import LibraTTS
    from audit_alphabet_quality import measure

    approved = json.loads(APPROVED.read_text(encoding='utf-8'))
    if (approved.get('userApproved') is not True or approved['voice'] != VOICE
            or approved['modelLanguage'] != 'id' or len(approved['samples']) != 7):
        raise ValueError('Approved Sofia sample profile changed')
    folder = ROOT / 'review/sofia-production' / datetime.now(timezone.utc).strftime('%Y%m%dT%H%M%S%fZ')
    catalog, saved = snapshot(folder)
    texts = inputs(catalog)
    report = {'provider': 'Libra-TTS', 'voice': VOICE, 'model': MODEL,
              'modelRevision': approved['modelRevision'], 'generatorVersion': importlib.metadata.version('libra-tts'),
              'productionSnapshot': saved, 'productionInstalled': False, 'clips': {}, 'status': 'generating',
              'approvedSamples': {'approval': 'Explicit user approval of seven Sofia samples',
                                  'samples': [{'id': c['id'], 'wavSha256': c['wavSha256']} for c in approved['samples']]},
              'humanListeningReview': False}

    def save():
        value = json.dumps(report, ensure_ascii=False, indent=2) + '\n'
        (folder / 'report.json').write_text(value, encoding='utf-8')
        (folder.parent / 'latest.json').write_text(value, encoding='utf-8')

    save()
    try:
        model_path = ROOT / '.dart_tool/libra-models/hub/models--Ekam--Libra-TTS/snapshots' / approved['modelRevision']
        if not (model_path / 'config.json').is_file():
            raise ValueError('Approved model revision not available locally')
        tts = LibraTTS(model=str(model_path), backend='onnx', threads=2, batch_size=1)
        if 'id' not in tts.languages or VOICE not in tts.voices:
            raise ValueError('Approved Indonesian Sofia unavailable; no fallback')
        approved_by_id = {c['id']: c for c in approved['samples']}
        for key, text in texts.items():
            print('Generating', key, repr(text), flush=True)
            audio = tts.synthesize(text, voice=VOICE, lang='id', seed=0)
            wav = folder / (key + '-raw.wav')
            sf.write(wav, audio, tts.sample_rate, subtype='FLOAT')
            if not len(audio) or not np.isfinite(audio).all() or np.max(np.abs(audio)) >= 1:
                raise ValueError('Invalid/clipped model PCM: ' + key)
            if key in approved_by_id:
                accepted = approved_by_id[key]
                accepted_path = ROOT / accepted['wavPath']
                if sha(accepted_path) != accepted['wavSha256']:
                    raise ValueError('Approved source checksum changed: ' + key)
                reference, rate = sf.read(accepted_path, dtype='float32')
                if rate != tts.sample_rate or not np.array_equal(audio, reference):
                    raise ValueError('Regenerated sample differs from approved PCM: ' + key)
            raw_quality = measure(wav)
            if not .2 < raw_quality['seconds'] < 5 or 'silent' in raw_quality['flags']:
                raise ValueError('Unexpected duration/silence: ' + key)
            gain = gain_for(raw_quality)
            mp3 = folder / (key + '.mp3')
            subprocess.run([imageio_ffmpeg.get_ffmpeg_exe(), '-v', 'error', '-y', '-i', str(wav),
                            '-af', f'volume={gain:.4f}dB', '-c:a', 'libmp3lame', '-b:a', '160k', str(mp3)],
                           check=True, capture_output=True)
            quality = measure(mp3)
            if quality['clippedSamples'] or quality['largeJumps'] or quality['peakDbfs'] > -2.8:
                raise ValueError('Encoded audio failed headroom/discontinuity check: ' + key)
            old = catalog['clips'][key]
            report['clips'][key] = {'text': old['text'], 'spokenText': text, 'path': old['path'],
                                     'stagedPath': mp3.relative_to(ROOT).as_posix(),
                                     'rawWavPath': wav.relative_to(ROOT).as_posix(), 'rawWavSha256': sha(wav),
                                     'voice': VOICE, 'provider': 'Libra-TTS', 'model': MODEL,
                                     'modelRevision': approved['modelRevision'], 'modelLanguage': 'id',
                                     'gender': 'Female', 'locale': 'id-ID', 'rate': '+0%', 'pitch': 'default',
                                     'generator': 'libra-tts ' + report['generatorVersion'],
                                     'gainDb': round(gain, 4), 'quality': quality,
                                     'sha256': quality['sha256'], 'durationSeconds': quality['seconds'],
                                     'approvedReferencePcmMatch': key in approved_by_id,
                                     'humanListeningReview': False}
            save()
        levels = [c['quality']['activeRmsDbfs'] for c in report['clips'].values()]
        report['activeSpeechRangeDbfs'] = [min(levels), max(levels)]
        if max(levels) - min(levels) > 3:
            raise ValueError('Speech level spread exceeds 3 dB; no installation')
        report['status'] = 'generated'
        if do_install:
            install(folder, report, catalog)
            report['status'] = 'installed'
    except Exception as error:
        report['status'] = 'failed'
        report['error'] = {'type': type(error).__name__, 'message': str(error)}
        raise
    finally:
        report['productionUnchanged'] = unchanged(saved)
        save()
    print(report['status'], '52 Sofia clips:', folder, flush=True)


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--install', action='store_true')
    args = parser.parse_args()
    generate(args.install)
