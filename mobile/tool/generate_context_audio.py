"""One contextual GadisNeural attempt for B/H/K/W. Never writes production assets."""
import argparse
import array
import asyncio
from datetime import datetime, timezone
import hashlib
import json
from pathlib import Path
import shutil
import subprocess
import wave

import edge_tts
import imageio_ffmpeg

from audit_alphabet_quality import ROOT, measure
from generate_azure_alphabet import VOICE

TARGETS = {'b': 'be', 'h': 'ha', 'k': 'ka', 'w': 'we'}
TICKS = 10_000_000


def pcm(path):
    data = subprocess.run([imageio_ffmpeg.get_ffmpeg_exe(), '-v', 'error', '-i', str(path),
                           '-f', 's16le', '-ac', '1', '-ar', '24000', '-'],
                          check=True, capture_output=True).stdout
    return array.array('h', data)


def write_wav(path, samples):
    with wave.open(str(path), 'wb') as output:
        output.setnchannels(1)
        output.setsampwidth(2)
        output.setframerate(24000)
        output.writeframes(samples.tobytes())


def word_window(samples, events, target):
    words = [e for e in events if e['type'] == 'WordBoundary']
    found = [i for i, e in enumerate(words) if e['text'].strip('.,:;!?').casefold() == target]
    if len(found) != 1:
        raise ValueError('Target must have exactly one WordBoundary; manual alignment required.')
    index = found[0]
    event = words[index]
    start = event['offset'] / TICKS
    end = (event['offset'] + event['duration']) / TICKS
    previous = (words[index - 1]['offset'] + words[index - 1]['duration']) / TICKS if index else 0
    following = words[index + 1]['offset'] / TICKS if index + 1 < len(words) else len(samples) / 24000
    if not 0 <= previous < start < end < following <= len(samples) / 24000:
        raise ValueError('Overlapping or invalid word timing; manual alignment required.')

    def quiet_cut(low, high, preferred):
        candidates = []
        for offset in range(max(0, round(low * 24000)), min(len(samples) - 240, round(high * 24000)), 120):
            block = samples[offset:offset + 240]
            if sum(v * v for v in block) / 240 < 100 ** 2:
                candidates.append((abs((offset + 120) / 24000 - preferred), offset + 120))
        if not candidates:
            raise ValueError('No safe quiet boundary; refusing to cut a phoneme.')
        return min(candidates)[1]

    first = quiet_cut(max(previous + .015, start - .14), start - .005, start - .07)
    last = quiet_cut(end + .005, min(following - .015, end + .16), end + .08)
    return first, last, {'wordStart': start, 'wordEnd': end,
                         'cutStart': first / 24000, 'cutEnd': last / 24000,
                         'method': 'WordBoundary plus quiet gaps; phoneme accuracy still needs listening review'}


async def generate():
    folder = ROOT / 'review/context-audio' / datetime.now(timezone.utc).strftime('%Y%m%dT%H%M%S%fZ')
    backup = folder / 'backup'
    backup.mkdir(parents=True)
    catalog_path = ROOT / 'assets/audio/alphabet/catalog.json'
    catalog_bytes = catalog_path.read_bytes()
    catalog = json.loads(catalog_bytes)
    shutil.copyfile(catalog_path, backup / 'catalog.json')
    snapshot = {}
    for key, clip in catalog['clips'].items():
        source = ROOT / clip['path']
        saved = backup / (key + '.mp3')
        shutil.copyfile(source, saved)
        snapshot[key] = {'path': clip['path'], 'sha256': hashlib.sha256(source.read_bytes()).hexdigest(),
                         'backupPath': saved.relative_to(ROOT).as_posix()}
    manifest = {'voice': VOICE, 'locale': 'id-ID', 'rate': '+0%', 'pitch': 'default',
                'productionSnapshot': snapshot, 'catalogSha256': hashlib.sha256(catalog_bytes).hexdigest(),
                'samples': [], 'productionInstalled': False, 'humanListeningReview': False,
                'status': 'generating', 'method': 'one Indonesian context per letter, no spelling/rate sweep'}
    latest = ROOT / 'review/context-audio/latest.json'

    def save():
        value = json.dumps(manifest, ensure_ascii=False, indent=2) + '\n'
        (folder / 'review.json').write_text(value, encoding='utf-8')
        latest.write_text(value, encoding='utf-8')

    save()
    try:
        voices = await asyncio.wait_for(edge_tts.list_voices(), 45)
        if not any(v.get('ShortName') == VOICE and v.get('Locale') == 'id-ID'
                   and v.get('Gender') == 'Female' for v in voices):
            raise RuntimeError('Female id-ID-GadisNeural unavailable; no substitute.')
        for key, target in TARGETS.items():
            text = f'Sekarang kita belajar nama huruf dalam bahasa Indonesia: {target}. Mari lanjutkan belajar.'
            raw = folder / f'{key}-context.mp3'
            metadata = folder / f'{key}-timing.jsonl'
            await asyncio.wait_for(edge_tts.Communicate(
                text, VOICE, rate='+0%', pitch='+0Hz', volume='+0%',
                boundary='WordBoundary', max_retries=0,
            ).save(str(raw), str(metadata)), 90)
            full = pcm(raw)
            raw_wav = folder / f'{key}-context.wav'
            write_wav(raw_wav, full)
            entry = {'id': key, 'target': target, 'context': text,
                     'rawPath': raw.relative_to(ROOT).as_posix(),
                     'rawWavPath': raw_wav.relative_to(ROOT).as_posix(),
                     'metadataPath': metadata.relative_to(ROOT).as_posix(),
                     'sourceQuality': measure(raw), 'humanListeningReview': False}
            try:
                events = [json.loads(line) for line in metadata.read_text(encoding='utf-8').splitlines()]
                first, last, alignment = word_window(full, events, target)
                excerpt = full[first:last]
                wav_path, mp3_path = folder / f'{key}-extracted.wav', folder / f'{key}-extracted.mp3'
                write_wav(wav_path, excerpt)
                subprocess.run([imageio_ffmpeg.get_ffmpeg_exe(), '-v', 'error', '-y', '-i', str(wav_path),
                                '-c:a', 'libmp3lame', '-b:a', '128k', str(mp3_path)], check=True, capture_output=True)
                entry.update({'path': mp3_path.relative_to(ROOT).as_posix(),
                              'wavPath': wav_path.relative_to(ROOT).as_posix(), 'alignment': alignment,
                              'quality': measure(mp3_path), 'extractionStatus': 'proposed-needs-listening',
                              'processing': 'No gain, fade, denoise or speed change; PCM extraction only'})
            except ValueError as error:
                entry.update({'extractionStatus': 'needs-manual-alignment', 'error': str(error)})
            manifest['samples'].append(entry)
            save()
            print(key.upper(), entry['extractionStatus'], flush=True)
        manifest['status'] = 'awaiting-listening-review'
    except Exception as error:
        manifest['status'] = 'generation-stopped'
        manifest['error'] = {'type': type(error).__name__, 'status': getattr(error, 'status', None),
                             'message': getattr(error, 'message', None) or str(error).split('url=')[0]}
        raise
    finally:
        unchanged = catalog_path.read_bytes() == catalog_bytes and all(
            hashlib.sha256((ROOT / clip['path']).read_bytes()).hexdigest() == clip['sha256']
            for clip in snapshot.values())
        manifest['productionUnchanged'] = unchanged
        save()
        if not unchanged:
            raise RuntimeError('Production assets changed outside this generator during review.')
    print('Review-only samples:', folder, '; production unchanged.', flush=True)


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.parse_args()
    try:
        asyncio.run(generate())
    except Exception as error:
        parser.exit(1, f'{type(error).__name__}: HTTP {getattr(error, "status", "n/a")}; generation stopped without retry.\n')
