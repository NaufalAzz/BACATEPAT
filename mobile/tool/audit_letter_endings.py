"""Measure tail periodicity/energy; acoustic hints never identify an unwanted phoneme."""
import json
from pathlib import Path

import numpy as np
import soundfile as sf

ROOT = Path(__file__).resolve().parents[1]


def frames(audio, rate):
    width, hop = round(.03 * rate), round(.005 * rate)
    result = []
    for offset in range(0, len(audio) - width + 1, hop):
        block = audio[offset:offset + width].astype(np.float64)
        power = np.mean(block * block)
        autocorrelation = np.correlate(block, block, mode='full')[width - 1:]
        periodicity = np.max(autocorrelation[round(rate / 500):round(rate / 100)]) / max(autocorrelation[0], 1e-12)
        spectrum = np.abs(np.fft.rfft(block * np.hanning(width))) ** 2 + 1e-16
        frequencies = np.fft.rfftfreq(width, 1 / rate)
        result.append({'start': offset / rate, 'end': (offset + width) / rate,
                       'rmsDbfs': float(10 * np.log10(max(power, 1e-12))),
                       'periodicity': float(periodicity),
                       'highFrequencyFraction': float(spectrum[frequencies > 4000].sum() / spectrum.sum()),
                       'spectralFlatness': float(np.exp(np.mean(np.log(spectrum))) / np.mean(spectrum))})
    return result


def analyze(audio, rate):
    rows = frames(audio, rate)
    if not rows:
        raise ValueError('Audio too short')
    threshold = max(-55, max(r['rmsDbfs'] for r in rows) - 30)
    voiced = [i for i, row in enumerate(rows) if row['rmsDbfs'] > threshold and row['periodicity'] > .65]
    active = [i for i, row in enumerate(rows) if row['rmsDbfs'] > threshold]
    end = rows[voiced[-1]]['end'] if voiced else None
    tail = [r for r in rows if end is not None and r['start'] >= end and r['rmsDbfs'] > threshold]
    return {'duration': len(audio) / rate, 'thresholdDbfs': threshold,
            'lastVoicedEnd': end, 'lastActiveEnd': rows[active[-1]]['end'] if active else None,
            'unvoicedTailSeconds': len(tail) * .005,
            'tailPeakDbfs': max((r['rmsDbfs'] for r in tail), default=None),
            'frames': rows,
            'interpretation': 'Periodicity loss may be breath, a valid consonant or a vowel release; listening required.'}


def main():
    production = json.loads((ROOT / 'review/sofia-production/latest.json').read_text(encoding='utf-8'))
    result = {'letters': {}, 'humanListeningReview': False}
    for key, clip in production['clips'].items():
        if '-word' in key:
            continue
        raw, rate = sf.read(ROOT / clip['rawWavPath'], dtype='float32')
        decoded, decoded_rate = sf.read(ROOT / clip['wavPath'], dtype='float32')
        decoded /= 10 ** (clip['gainDb'] / 20)
        result['letters'][key] = {'input': clip['spokenText'], 'rawPath': clip['rawWavPath'],
                                  'mp3Path': clip['path'], 'gainDb': clip['gainDb'],
                                  'raw': analyze(raw, rate), 'decoded': analyze(decoded, decoded_rate)}
    target = ROOT / 'review/letter-endings'
    target.mkdir(exist_ok=True)
    (target / 'audit.json').write_text(json.dumps(result, indent=2) + '\n')
    for key, clip in result['letters'].items():
        raw = clip['raw']
        print(key, 'voiced end', raw['lastVoicedEnd'], 'tail seconds', raw['unvoicedTailSeconds'],
              'tail level', raw['tailPeakDbfs'])


if __name__ == '__main__':
    main()
