"""One punctuation-only Sofia comparison; selective cuts require a genuine quiet gap."""
from dataclasses import asdict
import argparse
from datetime import datetime, timezone
import json
import os
from pathlib import Path
import subprocess

import numpy as np
import soundfile as sf
import imageio_ffmpeg

from audit_letter_endings import analyze, ROOT
from audit_alphabet_quality import measure
from generate_alternative_audio import snapshot, unchanged, sha
from generate_sofia_alphabet import gain_for

TARGETS = ['a', 'b', 'h', 'k', 'w']


def separate_tail(analysis):
    end = analysis['lastVoicedEnd']
    if end is None:
        return None
    quiet = []
    for row in analysis['frames']:
        if row['start'] < end:
            continue
        if row['rmsDbfs'] < analysis['thresholdDbfs']:
            quiet.append(row)
        else:
            if len(quiet) >= 5 and row['periodicity'] < .3:
                return {'cut': quiet[len(quiet) // 2]['start'],
                        'gapStart': quiet[0]['start'], 'gapEnd': row['start']}
            quiet = []
    return None


def generate(clarity_h=False):
    from libra_tts import LibraTTS
    os.environ.setdefault('HF_HOME', str(ROOT / '.dart_tool/libra-models'))
    previous = json.loads((ROOT / 'review/sofia-production/latest.json').read_text(encoding='utf-8'))
    audit = json.loads((ROOT / 'review/letter-endings/audit.json').read_text())
    if clarity_h:
        review = json.loads((ROOT / 'review/letter-endings/latest.json').read_text(encoding='utf-8'))
        folder = (ROOT / review['samples'][0]['path']).parent
        catalog = json.loads((ROOT / 'assets/audio/alphabet/catalog.json').read_text(encoding='utf-8'))
        saved = review['productionSnapshot']
        if any(c['id'] == 'h-clear' for c in review['samples']):
            raise ValueError('The single H clarity comparison already exists; do not repeat automatically')
    else:
        folder = ROOT / 'review/letter-endings' / datetime.now(timezone.utc).strftime('%Y%m%dT%H%M%S%fZ')
        catalog, saved = snapshot(folder)
        review = {'provider': 'Libra-TTS', 'voice': 'sofia', 'modelRevision': previous['modelRevision'],
              'locale': 'id-ID', 'modelLanguage': 'id', 'productionSnapshot': saved,
              'status': 'generating', 'productionInstalled': False, 'humanListeningReview': False,
              'samples': [], 'method': 'One punctuation-only input comparison; unchanged voice/language/seed/prosody'}

    def save():
        data = json.dumps(review, ensure_ascii=False, indent=2) + '\n'
        (folder / 'review.json').write_text(data, encoding='utf-8')
        (folder.parent / 'latest.json').write_text(data, encoding='utf-8')

    save()
    try:
        model = ROOT / '.dart_tool/libra-models/hub/models--Ekam--Libra-TTS/snapshots' / previous['modelRevision']
        tts = LibraTTS(model=str(model), backend='onnx', threads=2, batch_size=1)
        review['sampling'] = asdict(tts.cfg.sampling)
        for key in (['h'] if clarity_h else TARGETS):
            identifier = 'h-clear' if clarity_h else key
            old = previous['clips'][key]
            original_input = old['spokenText']
            text = original_input.removesuffix('.')
            utterances = tts.front.utterances(text, 'id')
            original_utterances = tts.front.utterances(original_input, 'id')
            if utterances != [text] or original_utterances != [original_input]:
                raise ValueError('Unexpected frontend normalization; stop without substitution')
            options = {'style': 'clear and informative'} if clarity_h else {}
            audio = tts.synthesize(text, voice='sofia', lang='id', seed=0, **options)
            raw = folder / (identifier + '-raw.wav')
            sf.write(raw, audio, tts.sample_rate, subtype='FLOAT')
            if not len(audio) or not np.isfinite(audio).all() or np.max(np.abs(audio)) >= 1:
                raise ValueError('Invalid model output: ' + key)
            metrics = measure(raw)
            if not .2 < metrics['seconds'] < 5:
                raise ValueError('Unexpected duration: ' + key)
            gain = gain_for(metrics)
            mp3 = folder / (identifier + '.mp3')
            subprocess.run([imageio_ffmpeg.get_ffmpeg_exe(), '-v', 'error', '-y', '-i', str(raw),
                            '-af', f'volume={gain:.4f}dB', '-c:a', 'libmp3lame', '-b:a', '160k', str(mp3)],
                           check=True, capture_output=True)
            decoded = folder / (identifier + '.wav')
            subprocess.run([imageio_ffmpeg.get_ffmpeg_exe(), '-v', 'error', '-y', '-i', str(mp3),
                            '-c:a', 'pcm_f32le', str(decoded)], check=True, capture_output=True)
            after = analyze(audio, tts.sample_rate)
            before = audit['letters'][key]['raw']
            gap = separate_tail(before)
            entry = {'id': identifier, 'letterId': key, 'label': catalog['clips'][key]['text'], 'input': text,
                     'style': options.get('style', 'default'),
                     'originalInput': original_input, 'normalizedInput': utterances,
                     'originalNormalizedInput': original_utterances,
                     'beforePath': (folder / 'backup' / (key + '.mp3')).relative_to(ROOT).as_posix(),
                     'beforeSha256': saved['clips'][key]['sha256'],
                     'beforeRawPath': old['rawWavPath'], 'beforeRawSha256': old['rawWavSha256'],
                     'path': mp3.relative_to(ROOT).as_posix(), 'wavPath': decoded.relative_to(ROOT).as_posix(),
                     'wavSha256': sha(decoded), 'rawPath': raw.relative_to(ROOT).as_posix(), 'rawSha256': sha(raw),
                     'quality': measure(mp3), 'gainDb': gain,
                     'beforeAnalysis': before, 'afterAnalysis': after, 'separatedGap': gap,
                     'trimmingApplied': False, 'humanListeningReview': False,
                     'note': 'No automatic vowel shortening. This candidate changes terminal punctuation only; no claim of phonetic correctness.'}
            review['samples'].append(entry)
            save()
            print(key, 'tail before/after', before['unvoicedTailSeconds'], after['unvoicedTailSeconds'],
                  'separated gap', gap, flush=True)
        review['status'] = 'awaiting-listening-review'
    except Exception as error:
        review['status'] = 'generation-stopped'
        review['error'] = {'type': type(error).__name__, 'message': str(error)}
        raise
    finally:
        review['productionUnchanged'] = unchanged(saved)
        save()
        if not review['productionUnchanged']:
            raise ValueError('Production changed during sample review')


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--clarity-h', action='store_true', help='One additional H sample with a trained clarity instruction')
    generate(parser.parse_args().clarity_h)
