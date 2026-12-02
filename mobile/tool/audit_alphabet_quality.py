"""Measure decoded PCM; flags are review hints, not judgments of pronunciation/noise."""
import array
import hashlib
import json
import math
from pathlib import Path
import subprocess

import imageio_ffmpeg

ROOT = Path(__file__).resolve().parents[1]


def measure(path):
    result = subprocess.run([
        imageio_ffmpeg.get_ffmpeg_exe(), '-v', 'error', '-i', str(path),
        '-f', 's16le', '-ac', '1', '-ar', '24000', '-',
    ], check=True, capture_output=True)
    pcm = array.array('h', result.stdout)
    if not pcm:
        raise ValueError('Empty decoded audio: ' + str(path))
    frames = [pcm[i:i + 480] for i in range(0, len(pcm), 480)]
    rms = math.sqrt(sum(v * v for v in pcm) / len(pcm))
    frame_rms = [math.sqrt(sum(v * v for v in frame) / len(frame)) for frame in frames]
    threshold = max(100, max(frame_rms) * .025)
    active = [i for i, level in enumerate(frame_rms) if level > threshold]
    active_rms = math.sqrt(sum(frame_rms[i] ** 2 for i in active) / len(active)) if active else 0
    peak = max(abs(v) for v in pcm)
    clipped = sum(abs(v) >= 32760 for v in pcm)
    leading = active[0] * .02 if active else len(pcm) / 24000
    trailing = max(0, len(pcm) / 24000 - (active[-1] + 1) * .02) if active else 0
    jumps = sum(abs(pcm[i] - pcm[i - 1]) > 24000 for i in range(1, len(pcm)))
    flags = []
    if clipped: flags.append('clipping')
    if leading > .35 or trailing > .65: flags.append('long-silence')
    if not active: flags.append('silent')
    if active and active_rms < 32768 * 10 ** (-30 / 20): flags.append('quiet-active-speech-review')
    if abs(sum(pcm) / len(pcm)) > 327: flags.append('dc-offset')
    if jumps > len(pcm) * .001: flags.append('large-discontinuities-review')
    if active and (active[0] == 0 or active[-1] == len(frames) - 1):
        flags.append('edge-cut-review')
    return {
        'seconds': round(len(pcm) / 24000, 3),
        'peakDbfs': round(20 * math.log10(max(peak, 1) / 32768), 2),
        'rmsDbfs': round(20 * math.log10(max(rms, 1) / 32768), 2),
        'activeRmsDbfs': round(20 * math.log10(max(active_rms, 1) / 32768), 2),
        'clippedSamples': clipped, 'largeJumps': jumps,
        'leadingSilenceSeconds': round(leading, 3), 'trailingSilenceSeconds': round(trailing, 3),
        'dcOffset': round(sum(pcm) / len(pcm), 2), 'flags': flags,
        'sha256': hashlib.sha256(path.read_bytes()).hexdigest(),
    }


def main():
    catalog = json.loads((ROOT / 'assets/audio/alphabet/catalog.json').read_text(encoding='utf-8'))
    clips = {}
    for key, clip in catalog['clips'].items():
        try:
            clips[key] = measure(ROOT / clip['path'])
            clips[key]['text'] = clip['text']
        except (OSError, ValueError, subprocess.CalledProcessError) as error:
            clips[key] = {'flags': ['decode-error'], 'error': str(error)}
    report = {'clips': clips, 'humanListeningReview': False,
              'limitations': 'PCM metrics cannot establish pronunciation, naturalness, or absence of perceptual distortion/noise.'}
    (ROOT / 'review/audio-quality-audit.json').write_text(json.dumps(report, indent=2) + '\n', encoding='utf-8')
    print(json.dumps({key: value['flags'] for key, value in clips.items() if value['flags']}))
    print('Audited', len(clips), 'clips; perceptual review is still required.')


if __name__ == '__main__':
    main()
