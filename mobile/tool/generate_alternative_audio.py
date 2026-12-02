"""Create seven local Libra/Sofia review samples; never replace production audio."""
import argparse
from datetime import datetime, timezone
import hashlib
import importlib.metadata
import json
import os
from pathlib import Path
import shutil
import subprocess

ROOT = Path(__file__).resolve().parents[1]
SAMPLES = [('b', 'bé.'), ('h', 'ha.'), ('k', 'ka.'), ('w', 'wé.'),
           ('b-word', 'Buku.'), ('k-word', 'Kucing.'), ('h-word', 'Hujan.')]
VOICE = 'sofia'
MODEL = 'Ekam/Libra-TTS'


def sha(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def snapshot(folder):
    catalog_path = ROOT / 'assets/audio/alphabet/catalog.json'
    catalog = json.loads(catalog_path.read_text(encoding='utf-8'))
    backup = folder / 'backup'
    backup.mkdir(parents=True)
    shutil.copyfile(catalog_path, backup / 'catalog.json')
    clips = {}
    for key, clip in catalog['clips'].items():
        source = ROOT / clip['path']
        shutil.copyfile(source, backup / (key + '.mp3'))
        clips[key] = {'path': clip['path'], 'sha256': sha(source)}
    return catalog, {'catalogSha256': sha(catalog_path), 'clips': clips}


def unchanged(saved):
    return sha(ROOT / 'assets/audio/alphabet/catalog.json') == saved['catalogSha256'] and all(
        sha(ROOT / clip['path']) == clip['sha256'] for clip in saved['clips'].values())


def generate():
    os.environ.setdefault('HF_HOME', str(ROOT / '.dart_tool/libra-models'))
    os.environ.setdefault('HF_HUB_DISABLE_TELEMETRY', '1')
    os.environ.setdefault('HF_HUB_DISABLE_XET', '1')
    import numpy as np
    import soundfile as sf
    import imageio_ffmpeg
    from libra_tts import LibraTTS
    from audit_alphabet_quality import measure

    folder = ROOT / 'review/alternative-audio' / datetime.now(timezone.utc).strftime('%Y%m%dT%H%M%S%fZ')
    catalog, saved = snapshot(folder)
    review = {'provider': 'Libra-TTS', 'model': MODEL, 'voice': VOICE, 'gender': 'Female',
              'locale': 'id-ID', 'modelLanguage': 'id', 'license': 'Apache-2.0',
              'source': 'https://huggingface.co/Ekam/Libra-TTS',
              'generatorVersion': importlib.metadata.version('libra-tts'),
              'productionSnapshot': saved, 'productionInstalled': False,
              'humanListeningReview': False, 'status': 'loading-model', 'samples': [],
              'processing': 'Default model prosody; no pitch/rate/filter/gain changes. One MP3 encode from PCM.'}

    def save():
        value = json.dumps(review, ensure_ascii=False, indent=2) + '\n'
        (folder / 'review.json').write_text(value, encoding='utf-8')
        (folder.parent / 'latest.json').write_text(value, encoding='utf-8')

    save()
    try:
        tts = LibraTTS(model=MODEL, backend='onnx', threads=2, batch_size=1)
        if 'id' not in tts.languages or VOICE not in tts.voices:
            raise RuntimeError('Indonesian language or Sofia unavailable; no fallback.')
        review['modelRevision'] = Path(tts.cfg.path).name
        review['sampleRate'] = tts.sample_rate
        review['status'] = 'generating'
        save()
        for key, text in SAMPLES:
            print('Synthesizing', key, repr(text), 'voice=sofia lang=id seed=0', flush=True)
            audio = tts.synthesize(text, voice=VOICE, lang='id', seed=0)
            wav = folder / (key + '.wav')
            sf.write(wav, audio, tts.sample_rate, subtype='FLOAT')
            if not len(audio) or not np.isfinite(audio).all() or np.max(np.abs(audio)) >= 1:
                raise ValueError('Empty/nonfinite/clipped model output: ' + key)
            if not .15 < len(audio) / tts.sample_rate < 12:
                raise ValueError('Unexpected duration; retained raw WAV, no retry: ' + key)
            mp3 = folder / (key + '.mp3')
            subprocess.run([imageio_ffmpeg.get_ffmpeg_exe(), '-v', 'error', '-y', '-i', str(wav),
                            '-c:a', 'libmp3lame', '-b:a', '192k', str(mp3)], check=True, capture_output=True)
            quality = measure(mp3)
            review['samples'].append({'id': key, 'label': catalog['clips'][key]['text'],
                                      'input': text, 'path': mp3.relative_to(ROOT).as_posix(),
                                      'wavPath': wav.relative_to(ROOT).as_posix(), 'wavSha256': sha(wav),
                                      'quality': quality, 'humanListeningReview': False})
            save()
            print(key, quality['seconds'], 'seconds; awaiting human review', flush=True)
        review['status'] = 'awaiting-listening-review'
    except Exception as error:
        review['status'] = 'generation-stopped'
        review['error'] = {'type': type(error).__name__, 'message': str(error)}
        raise
    finally:
        review['productionUnchanged'] = unchanged(saved)
        save()
        if not review['productionUnchanged']:
            raise RuntimeError('Production changed outside the review generator.')
    print('Seven review-only samples:', folder, flush=True)


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.parse_args()
    generate()
