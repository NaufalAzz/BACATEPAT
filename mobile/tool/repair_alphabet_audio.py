"""Back up the package and generate review-only comparisons; never install candidates."""
import argparse
import array
import asyncio
from datetime import datetime, timezone
import hashlib
import json
import math
from pathlib import Path
import shutil
import subprocess

import edge_tts
import imageio_ffmpeg

from audit_alphabet_quality import ROOT, measure
from generate_azure_alphabet import VOICE
from alphabet_pronunciation import LETTER_INPUTS, REVIEW_RATES

INPUTS = LETTER_INPUTS
RATES = REVIEW_RATES


def prepare(source, target):
    """Keep speech padding, apply bounded linear gain, and encode once at 128 kbps."""
    decoded = subprocess.run([imageio_ffmpeg.get_ffmpeg_exe(), '-v', 'error', '-i', str(source),
                              '-f', 's16le', '-ac', '1', '-ar', '24000', '-'], check=True, capture_output=True)
    pcm = array.array('h', decoded.stdout)
    frames = [pcm[i:i + 240] for i in range(0, len(pcm), 240)]
    levels = [math.sqrt(sum(v * v for v in frame) / len(frame)) for frame in frames]
    threshold = max(65, max(levels, default=0) * .012)
    active = [i for i, level in enumerate(levels) if level > threshold]
    if not active:
        raise ValueError('Silent generated sample')
    start = max(0, active[0] * 240 - 3360)
    end = min(len(pcm), (active[-1] + 1) * 240 + 4320)
    speech = [v for index in active for v in frames[index]]
    rms = math.sqrt(sum(v * v for v in speech) / len(speech))
    peak = max(abs(v) for v in pcm)
    gain = min(10 ** (6 / 20), max(10 ** (-6 / 20), 32768 * 10 ** (-22 / 20) / rms),
               32768 * 10 ** (-3 / 20) / max(peak, 1))
    trimmed = array.array('h', (round(v * gain) for v in pcm[start:end]))
    subprocess.run([imageio_ffmpeg.get_ffmpeg_exe(), '-v', 'error', '-y',
                    '-f', 's16le', '-ar', '24000', '-ac', '1', '-i', '-',
                    '-c:a', 'libmp3lame', '-b:a', '128k', '-ar', '24000', str(target)],
                   input=trimmed.tobytes(), check=True, capture_output=True)
    quality = measure(target)
    if quality['clippedSamples'] or quality['largeJumps'] or quality['seconds'] < .25:
        raise ValueError('Generated sample failed quality checks: ' + str(target))
    return quality, {'gainDb': round(20 * math.log10(gain), 2),
                     'trimStartSeconds': round(start / 24000, 3),
                     'trimEndSeconds': round((len(pcm) - end) / 24000, 3),
                     'encoder': 'libmp3lame 128k mono 24000 Hz; no denoise/compression/time stretching'}


async def generate(quiet_only=False):
    assets = ROOT / 'assets/audio/alphabet'
    catalog_path = assets / 'catalog.json'
    catalog = json.loads(catalog_path.read_text(encoding='utf-8'))
    previous = None
    inputs = INPUTS
    if quiet_only:
        previous = json.loads((ROOT / 'review/audio-quality/latest.json').read_text(encoding='utf-8'))
        folder = (ROOT / previous['backup']).parent
        backup = folder / 'backup'
        old = previous['old']
        audit = json.loads((ROOT / 'review/audio-quality-audit.json').read_text())['clips']
        inputs = {key: [catalog['clips'][key]['text'].lower()] for key, value in audit.items()
                  if 'quiet-active-speech-review' in value['flags'] and key not in previous['selected']}
        if not inputs:
            print('No additional quiet clips identified; no audio replaced.')
            return
    else:
        folder = ROOT / 'review/audio-quality' / datetime.now(timezone.utc).strftime('%Y%m%dT%H%M%S%fZ')
        folder.mkdir(parents=True)
        backup = folder / 'backup'
        backup.mkdir()
        shutil.copyfile(catalog_path, backup / 'catalog.json')
        old = {}
        for key, clip in catalog['clips'].items():
            saved = backup / (key + '.mp3')
            shutil.copyfile(ROOT / clip['path'], saved)
            old[key] = dict(clip, path=saved.relative_to(ROOT).as_posix())
    voices = await asyncio.wait_for(edge_tts.list_voices(), 45)
    if not any(v.get('ShortName') == VOICE and v.get('Locale') == 'id-ID'
               and v.get('Gender') == 'Female' for v in voices):
        raise RuntimeError('Female id-ID-GadisNeural unavailable; no fallback.')
    entries = []
    raw = folder / 'raw'
    samples = folder / 'samples'
    raw.mkdir(exist_ok=True)
    samples.mkdir(exist_ok=True)
    # No retry or alternate endpoint is used if the service rejects a request.
    for key, variations in inputs.items():
        for index, spoken in enumerate(variations):
            for rate in RATES:
                name = f'{key}-{index}-{rate.replace("%", "").replace("+", "p").replace("-", "m")}.mp3'
                downloaded = raw / name
                await asyncio.wait_for(edge_tts.Communicate(spoken, VOICE, rate=rate,
                                                           pitch='+0Hz', volume='+0%').save(str(downloaded)), 60)
                target = samples / name
                quality, processing = prepare(downloaded, target)
                entries.append({'id': key, 'input': spoken, 'rate': rate,
                                'path': target.relative_to(ROOT).as_posix(),
                                'rawPath': downloaded.relative_to(ROOT).as_posix(),
                                'quality': quality, 'processing': processing,
                                'humanListeningReview': False})
                print(key, repr(spoken), rate, quality['seconds'], 'seconds', flush=True)
                await asyncio.sleep(.5)
    selected = {key: next(e for e in entries if e['id'] == key and e['input'] == variations[0]
                          and e['rate'] == '+0%') for key, variations in inputs.items()}
    manifest = {'backup': backup.relative_to(ROOT).as_posix(), 'old': old, 'samples': entries,
                'selected': selected, 'humanListeningReview': False,
                'productionInstalled': False,
                'selectionNote': 'Review-only proposals. No production installation before listening approval.'}
    if previous:
        manifest['samples'] = previous['samples'] + entries
        manifest['selected'] = dict(previous['selected'], **selected)
    (folder / 'review.json').write_text(json.dumps(manifest, ensure_ascii=False, indent=2), encoding='utf-8')
    latest = ROOT / 'review/audio-quality/latest.json'
    latest.write_text(json.dumps(manifest, ensure_ascii=False, indent=2) + '\n', encoding='utf-8')
    print('Review only:', ', '.join(selected), '; production untouched; comparisons:', folder, flush=True)


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--quiet-only', action='store_true', help='Append candidates only for new quiet-speech audit flags.')
    args = parser.parse_args()
    try:
        asyncio.run(generate(args.quiet_only))
    except Exception as error:
        parser.exit(1, f'{type(error).__name__}: {error}; no service restriction bypass attempted.\n')
