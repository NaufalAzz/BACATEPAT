"""Decode every shipped MP3 and verify its transcript, hash, and non-silent PCM."""
import array
import hashlib
import json
from pathlib import Path
import subprocess

import imageio_ffmpeg
NAMES = 'A Be Ce De E Ef Ge Ha I Je Ka El Em En O Pe Ki Er Es Te U Ve We Eks Ye Zet'.split()
WORDS = 'Apel Buku Cicak Dadu Ember Foto Gajah Hujan Ikan Jeruk Kucing Lampu Mangga Nanas Obat Pisang Qari Roti Sapi Topi Ular Vas Wortel Xilofon Yoyo Zebra'.split()


def main():
    root = Path(__file__).resolve().parents[1]
    catalog = json.loads((root / 'assets/audio/alphabet/catalog.json').read_text(encoding='utf-8'))
    assert catalog['locale'] == 'id-ID'
    assert len(catalog['clips']) == 52
    expected = {chr(97 + index) + suffix: (text, folder)
                for index, pair in enumerate(zip(NAMES, WORDS))
                for text, folder, suffix in [(pair[0], 'letters', ''), (pair[1], 'words', '-word')]}
    assert set(catalog['clips']) == set(expected)
    assert len({clip['sha256'] for clip in catalog['clips'].values()}) == 52, 'Duplicate audio clips'
    results = []
    for key, clip in catalog['clips'].items():
        text, folder = expected[key]
        assert clip['text'] == text, key
        assert clip['path'] == f'assets/audio/alphabet/{folder}/{key[0]}.mp3', key
        assert clip['voice'] == 'sofia' and clip['gender'] == 'Female', key
        assert clip['provider'] == 'Libra-TTS' and clip['modelLanguage'] == 'id', key
        assert clip['locale'] == 'id-ID' and clip['rate'] == '+0%', key
        assert clip['pitch'] == 'default', key
        file = root / clip['path']
        assert hashlib.sha256(file.read_bytes()).hexdigest() == clip['sha256'], key
        decoded = subprocess.run([imageio_ffmpeg.get_ffmpeg_exe(), '-v', 'error', '-i', str(file),
                                  '-f', 's16le', '-ac', '1', '-ar', '22050', '-'],
                                 capture_output=True, check=True)
        pcm = array.array('h', decoded.stdout)
        duration = len(pcm) / 22050
        rms = (sum(v * v for v in pcm) / len(pcm)) ** .5
        assert .2 < duration < 5 and rms > 100, (key, duration, rms)
        results.append({'id': key, 'text': clip['text'], 'seconds': round(duration, 3),
                        'rms': round(rms), 'sha256Valid': True})
    (root / 'review/audio-asset-validation.json').write_text(
        json.dumps({'decoder': 'FFmpeg', 'clips': results, 'humanListeningReview': False}, indent=2) + '\n', encoding='utf-8')
    print(f'{len(results)} MP3 decoded; hashes match; every clip contains non-silent audio.')


if __name__ == '__main__':
    main()
