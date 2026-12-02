import contextlib
import hashlib
import io
import json
import os
from pathlib import Path
import shutil
import tempfile
import unittest
from unittest.mock import AsyncMock, patch
import xml.etree.ElementTree as ET

import generate_azure_alphabet as generator


class AzureGenerationTests(unittest.IsolatedAsyncioTestCase):
    async def run_generation(self, fail_last=False, gender='Female'):
        original = generator.ROOT / 'assets/audio/alphabet'
        with tempfile.TemporaryDirectory() as temporary:
            root = Path(temporary)
            assets = root / 'assets/audio/alphabet'
            shutil.copytree(original, assets)
            before = {str(p.relative_to(assets)): hashlib.sha256(p.read_bytes()).hexdigest()
                      for p in assets.rglob('*') if p.is_file()}
            calls = []

            def request(base, key, path, payload=None):
                self.assertEqual(base, 'https://southeastasia.tts.speech.microsoft.com')
                if payload is None:
                    return json.dumps([{'ShortName': generator.VOICE, 'Locale': 'id-ID',
                                        'Gender': gender}]).encode()
                calls.append(payload)
                if fail_last and b'Zebra' in payload:
                    raise RuntimeError('Service unavailable')
                fixture = original / 'letters/a.mp3'
                return (fixture if fixture.exists() else original / 'a.mp3').read_bytes()

            with patch.object(generator, 'ROOT', root), patch.object(generator, 'request', request), \
                 patch.dict(os.environ, {'AZURE_SPEECH_KEY': 'test-key',
                            'AZURE_SPEECH_REGION': 'southeastasia', 'AZURE_SPEECH_TIER': 'F0'}), \
                 patch.object(generator.asyncio, 'sleep', AsyncMock()), \
                 contextlib.redirect_stdout(io.StringIO()):
                if fail_last or gender != 'Female':
                    with self.assertRaises(RuntimeError):
                        await generator.generate()
                    after = {str(p.relative_to(assets)): hashlib.sha256(p.read_bytes()).hexdigest()
                             for p in assets.rglob('*') if p.is_file()}
                    self.assertEqual(before, after)
                else:
                    await generator.generate()
                    catalog = json.loads((assets / 'catalog.json').read_text(encoding='utf-8'))
                    self.assertEqual(len(catalog['clips']), 52)
                    self.assertEqual(len(calls), 52)
                    ns = {'s': 'http://www.w3.org/2001/10/synthesis'}
                    expected = [text for pair in zip(generator.NAMES, generator.WORDS) for text in pair]
                    for payload, text in zip(calls, expected):
                        tree = ET.fromstring(payload)
                        self.assertEqual(tree.attrib['{http://www.w3.org/XML/1998/namespace}lang'], 'id-ID')
                        self.assertEqual(tree.find('s:voice', ns).attrib['name'], generator.VOICE)
                        prosody = tree.find('.//s:prosody', ns)
                        key = chr(97 + generator.NAMES.index(text)) if text in generator.NAMES else None
                        self.assertEqual(prosody.attrib, {'rate': generator.speech_rate(key)})
                        self.assertEqual(prosody.find('s:sub', ns).attrib['alias'],
                                         generator.speech_input(key, text).rstrip('.'))
                    for key, clip in catalog['clips'].items():
                        folder = 'words' if key.endswith('-word') else 'letters'
                        self.assertEqual(clip['path'], f'assets/audio/alphabet/{folder}/{key[0]}.mp3')
                        self.assertTrue((root / clip['path']).is_file())
                        self.assertEqual(clip['voice'], generator.VOICE)
                        self.assertEqual(clip['rate'], generator.speech_rate(key))

    async def test_52_clips_have_consistent_voice_locale_rate_and_aliases(self):
        await self.run_generation()

    async def test_failure_preserves_existing_assets(self):
        await self.run_generation(fail_last=True)

    async def test_male_voice_is_rejected(self):
        await self.run_generation(gender='Male')

    async def test_missing_credentials_make_no_requests(self):
        with patch.dict(os.environ, {}, clear=True), patch.object(generator, 'request') as request:
            with self.assertRaisesRegex(RuntimeError, 'AZURE_SPEECH_KEY'):
                await generator.generate()
            request.assert_not_called()

    async def test_standard_tier_is_rejected_before_requests(self):
        with patch.dict(os.environ, {'AZURE_SPEECH_KEY': 'test', 'AZURE_SPEECH_REGION': 'eastus',
                                    'AZURE_SPEECH_TIER': 'S0'}), \
             patch.object(generator, 'request') as request:
            with self.assertRaisesRegex(RuntimeError, 'Free F0'):
                await generator.generate()
            request.assert_not_called()


if __name__ == '__main__':
    unittest.main()
