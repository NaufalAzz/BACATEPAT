"""Stage 52 licensed recordings for listening review without changing production."""
import argparse
from datetime import datetime, timezone
import json
from pathlib import Path
import shutil
import subprocess

from generate_alternative_audio import ROOT, sha, snapshot, unchanged


def validate_metadata(metadata):
    if (not str(metadata.get('speaker', '')).strip() or metadata.get('gender') != 'Female'
            or metadata.get('locale') != 'id-ID' or metadata.get('recordingPermission') is not True
            or not str(metadata.get('license', '')).strip()
            or not str(metadata.get('licenseEvidence', '')).strip()):
        raise ValueError('Require one female Indonesian speaker, permission, license and licenseEvidence.')


def sources(folder, catalog):
    found = {}
    for key, clip in catalog['clips'].items():
        stem = Path(clip['path']).relative_to('assets/audio/alphabet').with_suffix('')
        candidates = [folder / stem.with_suffix(ext) for ext in ('.wav', '.flac', '.mp3')]
        present = [p for p in candidates if p.is_file()]
        if len(present) != 1:
            raise ValueError('Require exactly one WAV/FLAC/MP3: ' + str(stem))
        found[key] = present[0]
    if len(found) != 52:
        raise ValueError('Expected 52 source recordings')
    return found


def import_recordings(folder):
    import imageio_ffmpeg
    from audit_alphabet_quality import measure
    metadata = json.loads((folder / 'speaker.json').read_text(encoding='utf-8'))
    validate_metadata(metadata)
    catalog = json.loads((ROOT / 'assets/audio/alphabet/catalog.json').read_text(encoding='utf-8'))
    clips = sources(folder, catalog)
    evidence = (folder / metadata['licenseEvidence']).resolve()
    if not evidence.is_relative_to(folder.resolve()) or not evidence.is_file():
        raise ValueError('licenseEvidence must name a real file inside the input folder')
    review_folder = ROOT / 'review/human-audio' / datetime.now(timezone.utc).strftime('%Y%m%dT%H%M%S%fZ')
    _, saved = snapshot(review_folder)
    shutil.copyfile(evidence, review_folder / 'recording-permission.txt')
    report = {'provider': 'Human recording', 'voice': metadata['speaker'], 'gender': 'Female',
              'locale': 'id-ID', 'license': metadata['license'], 'status': 'importing',
              'productionSnapshot': saved, 'productionInstalled': False, 'humanListeningReview': False,
              'samples': []}
    try:
        for key, source in clips.items():
            raw = review_folder / (key + '-source' + source.suffix)
            shutil.copyfile(source, raw)
            mp3, wav = review_folder / (key + '.mp3'), review_folder / (key + '.wav')
            executable = imageio_ffmpeg.get_ffmpeg_exe()
            subprocess.run([executable, '-v', 'error', '-y', '-i', str(raw), '-vn',
                            '-c:a', 'pcm_f32le', str(wav)], check=True, capture_output=True)
            if source.suffix == '.mp3':
                shutil.copyfile(source, mp3)
            else:
                subprocess.run([executable, '-v', 'error', '-y', '-i', str(raw), '-vn',
                                '-c:a', 'libmp3lame', '-b:a', '192k', str(mp3)], check=True, capture_output=True)
            quality = measure(mp3)
            if quality['clippedSamples'] or 'silent' in quality['flags'] or not .15 < quality['seconds'] < 12:
                raise ValueError('Invalid/clipped/silent recording: ' + key)
            report['samples'].append({'id': key, 'label': catalog['clips'][key]['text'],
                                      'input': catalog['clips'][key]['text'],
                                      'path': mp3.relative_to(ROOT).as_posix(),
                                      'wavPath': wav.relative_to(ROOT).as_posix(), 'wavSha256': sha(wav),
                                      'quality': quality, 'humanListeningReview': False})
        report['status'] = 'awaiting-listening-review'
    except Exception as error:
        report['status'] = 'import-stopped'
        report['error'] = {'type': type(error).__name__, 'message': str(error)}
        raise
    finally:
        report['productionUnchanged'] = unchanged(saved)
        data = json.dumps(report, ensure_ascii=False, indent=2) + '\n'
        (review_folder / 'review.json').write_text(data, encoding='utf-8')
        (review_folder.parent / 'latest.json').write_text(data, encoding='utf-8')
    print('Imported for review only:', review_folder)


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('folder', type=Path, help='speaker.json, permission evidence, letters/a.wav–z.wav and words/a.wav–z.wav')
    args = parser.parse_args()
    import_recordings(args.folder.resolve())
