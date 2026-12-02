"""Generate 52 Indonesian MP3s once using edge-tts; playback stays offline."""
import argparse
import array
import asyncio
import hashlib
import importlib.metadata
import json
from pathlib import Path
import shutil
import subprocess
import tempfile

import edge_tts
import imageio_ffmpeg

from generate_azure_alphabet import NAMES, WORDS, VOICE
from alphabet_pronunciation import speech_input, speech_rate

ROOT = Path(__file__).resolve().parents[1]


def decode(path):
    result = subprocess.run([
        imageio_ffmpeg.get_ffmpeg_exe(), '-v', 'error', '-i', str(path),
        '-f', 's16le', '-ac', '1', '-ar', '24000', '-',
    ], check=True, capture_output=True)
    pcm = array.array('h', result.stdout)
    duration = len(pcm) / 24000
    rms = (sum(v * v for v in pcm) / len(pcm)) ** .5 if pcm else 0
    if not .2 < duration < 5 or rms < 100:
        raise RuntimeError('Invalid or silent MP3: ' + path.name)
    return round(duration, 3)


async def generate(args):
    voices = await asyncio.wait_for(edge_tts.list_voices(), timeout=45)
    voice = next((v for v in voices if v['ShortName'] == VOICE), None)
    if not voice or voice.get('Locale') != 'id-ID' or voice.get('Gender') != 'Female':
        raise RuntimeError('Female id-ID-GadisNeural is unavailable; no fallback allowed.')
    print('Voice available:', VOICE, 'Female, id-ID; per-clip rate 0/-10%, pitch +0Hz.', flush=True)
    destination = ROOT / 'assets/audio/alphabet'
    catalog_path = destination / 'catalog.json'
    catalog = json.loads(catalog_path.read_text(encoding='utf-8'))
    items = {}
    for index, (name, word) in enumerate(zip(NAMES, WORDS)):
        letter = chr(97 + index)
        items[letter] = (name, f'letters/{letter}.mp3')
        items[letter + '-word'] = (word, f'words/{letter}.mp3')
    # Check representative vowel/consonant/word samples before requesting the full set.
    samples = ['a', 'e', 'q', 'a-word', 'x-word']
    order = samples if args.check_only else samples + [key for key in items if key not in samples]
    clips = {}
    with tempfile.TemporaryDirectory(dir=destination, prefix='.neural-') as temporary:
        staged = []
        for key in order:
            text, relative = items[key]
            output = Path(temporary) / (key + '.mp3')
            spoken = speech_input(key, text)
            rate = speech_rate(key)
            try:
                await asyncio.wait_for(edge_tts.Communicate(
                    spoken, VOICE, rate=rate, pitch='+0Hz', volume='+0%',
                ).save(str(output)), timeout=60)
                seconds = decode(output)
            except Exception as error:
                raise RuntimeError(f'{key}: {type(error).__name__}: {error}. '
                                   'Generation stopped; existing assets were not replaced.') from error
            clips[key] = {
                'text': text, 'spokenText': spoken, 'path': 'assets/audio/alphabet/' + relative,
                'voice': VOICE, 'gender': 'Female', 'locale': 'id-ID',
                'rate': rate, 'pitch': 'default',
                'generator': 'edge-tts ' + str(importlib.metadata.version('edge-tts')),
                'sha256': hashlib.sha256(output.read_bytes()).hexdigest(),
                'durationSeconds': seconds, 'humanListeningReview': False,
            }
            staged.append((output, destination / relative))
            print(key, text, seconds, 'seconds; decoded', flush=True)
            await asyncio.sleep(.5)
        if args.check_only:
            review = ROOT / 'review/audio-samples'
            review.mkdir(parents=True, exist_ok=True)
            for output, target in staged:
                shutil.copyfile(output, review / output.name)
            print('5 samples decoded in review/audio-samples; production unchanged.', flush=True)
            return
        if len(clips) != 52:
            raise RuntimeError('Incomplete package; no assets replaced.')
        for output, target in staged:
            target.parent.mkdir(parents=True, exist_ok=True)
            # Create assets under the destination ACL, not the private staging directory ACL.
            shutil.copyfile(output, target)
        catalog.update({
            'locale': 'id-ID', 'voice': VOICE, 'gender': 'Female', 'rate': 'per-clip',
            'pitch': 'default', 'generator': 'edge-tts ' + str(importlib.metadata.version('edge-tts')),
            'clips': {key: clips[key] for key in items},
            'source': 'https://github.com/rany2/edge-tts',
            'license': 'Edge service output; public redistribution rights not verified. See README.md.',
            'humanListeningReview': False, 'reviewedLetters': [], 'teacher': {},
        })
        for obsolete in ['letterVoice', 'letterGenerator']:
            catalog.pop(obsolete, None)
        pending = catalog_path.with_suffix('.json.tmp')
        pending.write_text(json.dumps(catalog, ensure_ascii=False, indent=2) + '\n', encoding='utf-8')
        pending.replace(catalog_path)
        # Remove the superseded mixed-voice package only after the new catalog is committed.
        for key in items:
            (destination / (key + '.mp3')).unlink(missing_ok=True)
    print('52 MP3s installed. Human listening review and distribution rights remain pending.', flush=True)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--check-only', action='store_true', help='Check voice and five samples without replacing assets.')
    args = parser.parse_args()
    try:
        asyncio.run(generate(args))
    except Exception as error:
        parser.exit(1, f'{type(error).__name__}: {error}\n')


if __name__ == '__main__':
    main()
