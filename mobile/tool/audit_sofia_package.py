"""Decode the installed package, preserve PCM comparisons and verify all fingerprints."""
import json
import re
from pathlib import Path
import subprocess

import imageio_ffmpeg
from audit_alphabet_quality import measure
from generate_alternative_audio import ROOT, sha


def main():
    latest = ROOT / 'review/sofia-production/latest.json'
    report = json.loads(latest.read_text(encoding='utf-8'))
    if not report['productionInstalled'] or len(report['clips']) != 52:
        raise ValueError('Complete installed Sofia package required')
    folder = (ROOT / next(iter(report['clips'].values()))['stagedPath']).parent
    catalog = json.loads((ROOT / 'assets/audio/alphabet/catalog.json').read_text(encoding='utf-8'))
    approved_ids = {c['id'] for c in report['approvedSamples']['samples']}
    encoding = {'codec': 'MP3', 'sampleRate': 24000, 'channels': 1, 'bitrateKbps': 160}
    for key, clip in report['clips'].items():
        source = ROOT / clip['path']
        if sha(source) != clip['sha256'] or clip['sha256'] != catalog['clips'][key]['sha256']:
            raise ValueError('Installed/catalog/staging hash mismatch: ' + key)
        quality = measure(source)
        decoded = subprocess.run([imageio_ffmpeg.get_ffmpeg_exe(), '-hide_banner', '-i', str(source),
                                  '-f', 'null', '-'], check=True, capture_output=True, text=True)
        if not re.search(r'Audio: mp3[^\n]*24000 Hz, mono[^\n]*160 kb/s', decoded.stderr):
            raise ValueError('Unexpected encoded audio format: ' + key)
        if quality['clippedSamples'] or quality['largeJumps']:
            raise ValueError('Clipping or discontinuity: ' + key)
        wav = folder / (key + '.wav')
        subprocess.run([imageio_ffmpeg.get_ffmpeg_exe(), '-v', 'error', '-y', '-i', str(source),
                        '-c:a', 'pcm_f32le', str(wav)], check=True, capture_output=True)
        if abs(measure(wav)['rmsDbfs'] - quality['rmsDbfs']) > .01:
            raise ValueError('MP3/WAV PCM RMS mismatch: ' + key)
        clip.update({'wavPath': wav.relative_to(ROOT).as_posix(), 'wavSha256': sha(wav), 'quality': quality})
        clip['approvedReferencePcmMatch'] = key in approved_ids
        clip['humanListeningReview'] = False
        catalog['clips'][key]['humanListeningReview'] = False
        catalog['clips'][key]['approvedReferencePcmMatch'] = key in approved_ids
        catalog['clips'][key]['encoding'] = encoding
        report['productionSnapshot']['clips'][key]['backupPath'] = (folder / 'backup' / (key + '.mp3')).relative_to(ROOT).as_posix()
    report['installedAudit'] = {'clips': 52, 'allChecksumsMatch': True, 'decoded': 52,
                                'humanListeningReview': False,
                                'limitations': 'PCM tests do not establish absence of perceptual noise, artifacts or pronunciation errors.'}
    report['encoding'] = encoding
    catalog['encoding'] = encoding
    value = json.dumps(report, ensure_ascii=False, indent=2) + '\n'
    (ROOT / 'assets/audio/alphabet/catalog.json').write_text(json.dumps(catalog, ensure_ascii=False, indent=2) + '\n', encoding='utf-8')
    latest.write_text(value, encoding='utf-8')
    (folder / 'report.json').write_text(value, encoding='utf-8')
    print('52 installed Sofia MP3s decoded; fingerprints match; WAV comparisons written.')
    print('Speech RMS range:', report['activeSpeechRangeDbfs'])


if __name__ == '__main__':
    main()
