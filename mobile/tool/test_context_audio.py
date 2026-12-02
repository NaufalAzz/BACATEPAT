import array
import contextlib
import hashlib
import io
import json
from pathlib import Path
import shutil
import tempfile
import unittest
from unittest.mock import AsyncMock, patch

import generate_context_audio as context
import repair_alphabet_audio as legacy


class WindowTests(unittest.TestCase):
    def events(self):
        return [{'type': 'WordBoundary', 'text': text, 'offset': round(start * context.TICKS),
                 'duration': round(duration * context.TICKS)}
                for text, start, duration in [('ini', .05, .1), ('be', .35, .15), ('mari', .8, .1)]]

    def test_window_keeps_target_between_neighbor_words(self):
        samples = array.array('h', [0] * 24000)
        samples[8400:12000] = array.array('h', [2000] * 3600)
        first, last, _ = context.word_window(samples, self.events(), 'be')
        self.assertLess(first / 24000, .35)
        self.assertGreater(last / 24000, .5)
        self.assertGreater(first / 24000, .15)
        self.assertLess(last / 24000, .8)

    def test_missing_quiet_gaps_or_ambiguous_target_refuses_extraction(self):
        with self.assertRaisesRegex(ValueError, 'quiet boundary'):
            context.word_window(array.array('h', [4000] * 24000), self.events(), 'be')
        with self.assertRaisesRegex(ValueError, 'exactly one'):
            context.word_window(array.array('h', [0] * 24000), self.events() * 2, 'be')


class WorkflowTests(unittest.IsolatedAsyncioTestCase):
    async def test_one_context_per_letter_and_no_production_install(self):
        reference = json.loads((context.ROOT / 'review/context-audio/latest.json').read_text(encoding='utf-8'))
        source_root = context.ROOT
        with tempfile.TemporaryDirectory() as temporary:
            root = Path(temporary)
            shutil.copytree(source_root / 'assets/audio/alphabet', root / 'assets/audio/alphabet')
            before = {str(p.relative_to(root)): hashlib.sha256(p.read_bytes()).hexdigest()
                      for p in (root / 'assets/audio/alphabet').rglob('*') if p.is_file()}
            calls = []

            class Service:
                def __init__(self, text, voice, **options):
                    calls.append((text, voice, options))
                    self.entry = next(e for e in reference['samples'] if e['context'] == text)

                async def save(self, audio, metadata):
                    shutil.copyfile(source_root / self.entry['rawPath'], audio)
                    shutil.copyfile(source_root / self.entry['metadataPath'], metadata)

            with patch.object(context, 'ROOT', root), \
                 patch.object(context.edge_tts, 'list_voices', AsyncMock(return_value=[
                     {'ShortName': context.VOICE, 'Locale': 'id-ID', 'Gender': 'Female'}])), \
                 patch.object(context.edge_tts, 'Communicate', Service), contextlib.redirect_stdout(io.StringIO()):
                await context.generate()
            after = {str(p.relative_to(root)): hashlib.sha256(p.read_bytes()).hexdigest()
                     for p in (root / 'assets/audio/alphabet').rglob('*') if p.is_file()}
            self.assertEqual(after, before)
            self.assertEqual(len(calls), 4)
            self.assertTrue(all(c[2] == {'rate': '+0%', 'pitch': '+0Hz', 'volume': '+0%',
                                       'boundary': 'WordBoundary', 'max_retries': 0} for c in calls))
            review = json.loads((root / 'review/context-audio/latest.json').read_text(encoding='utf-8'))
            self.assertEqual(len(review['productionSnapshot']), 52)
            self.assertTrue(review['productionUnchanged'])
            self.assertFalse(review['productionInstalled'])
            self.assertFalse(review['humanListeningReview'])

    async def test_old_repair_workflow_now_only_stages_comparisons(self):
        source_root = legacy.ROOT
        with tempfile.TemporaryDirectory() as temporary:
            root = Path(temporary)
            shutil.copytree(source_root / 'assets/audio/alphabet', root / 'assets/audio/alphabet')
            before = (root / 'assets/audio/alphabet/catalog.json').read_bytes()
            hashes = {p.name: hashlib.sha256(p.read_bytes()).hexdigest()
                      for p in (root / 'assets/audio/alphabet/letters').glob('*.mp3')}

            class Service:
                def __init__(self, *args, **kwargs): pass
                async def save(self, path):
                    shutil.copyfile(source_root / 'assets/audio/alphabet/letters/b.mp3', path)

            with patch.object(legacy, 'ROOT', root), patch.object(legacy, 'INPUTS', {'b': ['be']}), \
                 patch.object(legacy, 'RATES', ['+0%']), \
                 patch.object(legacy.edge_tts, 'list_voices', AsyncMock(return_value=[
                     {'ShortName': context.VOICE, 'Locale': 'id-ID', 'Gender': 'Female'}])), \
                 patch.object(legacy.edge_tts, 'Communicate', Service), \
                 patch.object(legacy.asyncio, 'sleep', AsyncMock()), contextlib.redirect_stdout(io.StringIO()):
                await legacy.generate()
            self.assertEqual((root / 'assets/audio/alphabet/catalog.json').read_bytes(), before)
            self.assertEqual({p.name: hashlib.sha256(p.read_bytes()).hexdigest()
                              for p in (root / 'assets/audio/alphabet/letters').glob('*.mp3')}, hashes)
            review = json.loads((root / 'review/audio-quality/latest.json').read_text(encoding='utf-8'))
            self.assertFalse(review['productionInstalled'])


if __name__ == '__main__':
    unittest.main()
