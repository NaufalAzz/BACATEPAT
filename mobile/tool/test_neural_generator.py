import argparse
import contextlib
import hashlib
import io
import json
from pathlib import Path
import shutil
import tempfile
import unittest
from unittest.mock import AsyncMock, patch

import generate_neural_alphabet as generator


class GenerationTests(unittest.IsolatedAsyncioTestCase):
    async def run_generation(self, fail_last=False, check_only=False, gender='Female', corrupt=False):
        original = generator.ROOT / 'assets/audio/alphabet'
        fixture = original / 'letters/a.mp3'
        if not fixture.exists():
            fixture = original / 'a.mp3'
        audio = fixture.read_bytes()
        with tempfile.TemporaryDirectory() as temporary:
            root = Path(temporary)
            assets = root / 'assets/audio/alphabet'
            shutil.copytree(original, assets)
            def hashes():
                return {str(p.relative_to(assets)): hashlib.sha256(p.read_bytes()).hexdigest()
                        for p in assets.rglob('*') if p.is_file()}
            before = hashes()
            calls = []

            class RecordingService:
                def __init__(self, text, voice, **options):
                    self.text = text
                    calls.append((text, voice, options))

                async def save(self, destination):
                    if fail_last and self.text == 'zebra.':
                        raise RuntimeError('Service unavailable')
                    Path(destination).write_bytes(b'invalid MP3' if corrupt else audio)

            with patch.object(generator, 'ROOT', root), \
                 patch.object(generator.edge_tts, 'list_voices', AsyncMock(return_value=[
                     {'ShortName': generator.VOICE, 'Locale': 'id-ID', 'Gender': gender}])), \
                 patch.object(generator.edge_tts, 'Communicate', RecordingService), \
                 patch.object(generator.asyncio, 'sleep', AsyncMock()), \
                 contextlib.redirect_stdout(io.StringIO()):
                args = argparse.Namespace(check_only=check_only)
                if fail_last or gender != 'Female' or corrupt:
                    with self.assertRaises(RuntimeError):
                        await generator.generate(args)
                    self.assertEqual(hashes(), before)
                else:
                    await generator.generate(args)
                    if check_only:
                        self.assertEqual(len(calls), 5)
                        self.assertEqual(hashes(), before)
                        self.assertEqual(len(list((root / 'review/audio-samples').glob('*.mp3'))), 5)
                        return
                    catalog = json.loads((assets / 'catalog.json').read_text(encoding='utf-8'))
                    self.assertEqual(len(catalog['clips']), 52)
                    self.assertEqual(len(calls), 52)
                    expected = {generator.speech_input(chr(97 + i) + suffix, text):
                                generator.speech_rate(chr(97 + i) + suffix)
                                for i, pair in enumerate(zip(generator.NAMES, generator.WORDS))
                                for text, suffix in [(pair[0], ''), (pair[1], '-word')]}
                    self.assertEqual({c[0] for c in calls}, set(expected))
                    for text, voice, options in calls:
                        self.assertEqual(voice, 'id-ID-GadisNeural')
                        self.assertEqual(options, {'rate': expected[text], 'pitch': '+0Hz', 'volume': '+0%'})
                    for key, clip in catalog['clips'].items():
                        folder = 'words' if key.endswith('-word') else 'letters'
                        self.assertEqual(clip['path'], f'assets/audio/alphabet/{folder}/{key[0]}.mp3')
                        self.assertTrue((root / clip['path']).is_file())
                        self.assertEqual(clip['voice'], generator.VOICE)
                        self.assertEqual(clip['rate'], generator.speech_rate(key))
                        self.assertFalse(clip['humanListeningReview'])
                    self.assertEqual(list(assets.glob('*.mp3')), [])

    async def test_success_replaces_all_52_with_one_indonesian_female_voice(self):
        await self.run_generation()

    async def test_failed_last_download_preserves_entire_package(self):
        await self.run_generation(fail_last=True)

    async def test_preflight_checks_samples_without_replacing_assets(self):
        await self.run_generation(check_only=True)

    async def test_male_voice_is_rejected(self):
        await self.run_generation(gender='Male')

    async def test_invalid_mp3_is_rejected_without_replacement(self):
        await self.run_generation(corrupt=True)


if __name__ == '__main__':
    unittest.main()
