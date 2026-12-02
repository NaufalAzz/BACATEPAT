"""Generate 52 local MP3s once through the official Azure Speech REST API."""
import argparse
import asyncio
import hashlib
import json
import os
from pathlib import Path
import re
import shutil
import subprocess
import tempfile
from urllib.error import HTTPError
from urllib.request import Request, urlopen
from xml.sax.saxutils import escape

import imageio_ffmpeg
from alphabet_pronunciation import speech_input, speech_rate

ROOT = Path(__file__).resolve().parents[1]
VOICE = 'id-ID-GadisNeural'
NAMES = 'A Be Ce De E Ef Ge Ha I Je Ka El Em En O Pe Ki Er Es Te U Ve We Eks Ye Zet'.split()
WORDS = 'Apel Buku Cicak Dadu Ember Foto Gajah Hujan Ikan Jeruk Kucing Lampu Mangga Nanas Obat Pisang Qari Roti Sapi Topi Ular Vas Wortel Xilofon Yoyo Zebra'.split()


def ssml(text):
    key = chr(97 + NAMES.index(text)) if text in NAMES else None
    alias = speech_input(key, text).rstrip('.')
    rate = speech_rate(key)
    # Lowercase aliases avoid treating mapped names as English initialisms.
    return ('<speak version="1.0" xmlns="http://www.w3.org/2001/10/synthesis" '
            'xml:lang="id-ID"><voice name="' + VOICE + '">'
            '<prosody rate="' + rate + '"><sub alias="' + escape(alias, {'"': '&quot;'})
            + '">' + escape(text) + '</sub></prosody></voice></speak>')


def request(base, key, path, payload=None):
    headers = {'Ocp-Apim-Subscription-Key': key, 'User-Agent': 'BacaTepat-audio-generator'}
    if payload is not None:
        headers.update({'Content-Type': 'application/ssml+xml',
                        'X-Microsoft-OutputFormat': 'audio-24khz-48kbitrate-mono-mp3'})
    try:
        with urlopen(Request(base + path, data=payload, headers=headers), timeout=60) as response:
            return response.read()
    except HTTPError as error:
        raise RuntimeError(f'Azure Speech HTTP {error.code}; check resource, quota, and region.') from None


async def generate():
    key = os.environ.get('AZURE_SPEECH_KEY', '')
    region = os.environ.get('AZURE_SPEECH_REGION', '')
    if not key or not re.fullmatch('[a-z0-9-]+', region):
        raise RuntimeError('Set AZURE_SPEECH_KEY and AZURE_SPEECH_REGION locally; do not send keys in chat.')
    if os.environ.get('AZURE_SPEECH_TIER') != 'F0':
        raise RuntimeError('Select Free F0 in Azure, then set AZURE_SPEECH_TIER=F0. '
                           'This declaration does not verify the actual resource tier.')
    base = f'https://{region}.tts.speech.microsoft.com'
    voices = json.loads(await asyncio.to_thread(request, base, key, '/cognitiveservices/voices/list'))
    voice = next((v for v in voices if v['ShortName'] == VOICE), None)
    if not voice or voice.get('Locale') != 'id-ID' or voice.get('Gender') != 'Female':
        raise RuntimeError('Female id-ID-GadisNeural is required; no substitute is allowed.')
    destination = ROOT / 'assets/audio/alphabet'
    catalog_path = destination / 'catalog.json'
    catalog = json.loads(catalog_path.read_text(encoding='utf-8'))
    clips = {}
    # A failed download or decode leaves the existing assets and catalog untouched.
    with tempfile.TemporaryDirectory(dir=destination, prefix='.neural-') as temporary:
        staged = []
        for index, (name, word) in enumerate(zip(NAMES, WORDS)):
            letter = chr(97 + index)
            for folder, text, suffix in [('letters', name, ''), ('words', word, '-word')]:
                output = Path(temporary) / (letter + suffix + '.mp3')
                for attempt in range(3):
                    try:
                        audio = await asyncio.to_thread(request, base, key, '/cognitiveservices/v1',
                                                        ssml(text).encode('utf-8'))
                        output.write_bytes(audio)
                        result = subprocess.run([
                            imageio_ffmpeg.get_ffmpeg_exe(), '-v', 'error', '-i', str(output),
                            '-f', 's16le', '-ac', '1', '-ar', '24000', '-',
                        ], check=True, capture_output=True)
                        seconds = len(result.stdout) / 48000
                        if not .15 < seconds < 5 or not any(result.stdout):
                            raise RuntimeError('Invalid or silent clip: ' + letter + suffix)
                        break
                    except Exception:
                        if attempt == 2:
                            raise
                        await asyncio.sleep(2 ** attempt)
                relative = f'assets/audio/alphabet/{folder}/{letter}.mp3'
                staged.append((output, ROOT / relative))
                clips[letter + suffix] = {
                    'text': text, 'spokenText': speech_input(letter + suffix, text), 'path': relative,
                    'voice': VOICE, 'gender': 'Female', 'locale': 'id-ID',
                    'rate': speech_rate(letter + suffix), 'pitch': 'default', 'generator': 'Azure Speech REST',
                    'sha256': hashlib.sha256(audio).hexdigest(),
                    'durationSeconds': round(seconds, 3), 'humanListeningReview': False,
                }
                print(letter.upper(), folder, text, round(seconds, 3), 'seconds', flush=True)
                await asyncio.sleep(3.1)  # Stay below the F0 request-per-minute limit.
        for output, target in staged:
            target.parent.mkdir(parents=True, exist_ok=True)
            shutil.copyfile(output, target)
        catalog.update({
            'locale': 'id-ID', 'voice': VOICE, 'gender': 'Female', 'rate': 'per-clip',
            'pitch': 'default', 'generator': 'Azure Speech REST', 'clips': clips,
            'source': 'https://learn.microsoft.com/azure/ai-services/speech-service/rest-text-to-speech',
            'license': 'Azure Speech output; subject to the resource account Microsoft terms.',
            'humanListeningReview': False, 'reviewedLetters': [], 'teacher': {},
        })
        for obsolete in ['letterVoice', 'letterGenerator']:
            catalog.pop(obsolete, None)
        pending = catalog_path.with_suffix('.json.tmp')
        pending.write_text(json.dumps(catalog, ensure_ascii=False, indent=2) + '\n', encoding='utf-8')
        pending.replace(catalog_path)
    print('52 MP3s generated. Human pronunciation review is still required before release.', flush=True)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.parse_args()
    try:
        asyncio.run(generate())
    except (RuntimeError, OSError, subprocess.CalledProcessError) as error:
        parser.exit(1, str(error) + '\n')


if __name__ == '__main__':
    main()
