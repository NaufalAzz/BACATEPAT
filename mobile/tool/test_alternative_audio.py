import json
from pathlib import Path
import shutil
import sys
import tempfile
import types
import unittest
from unittest.mock import patch

import numpy as np
import generate_alternative_audio as generator
import import_human_alphabet as human


class AlternativeTests(unittest.TestCase):
    def setUp(self):
        self.temporary = tempfile.TemporaryDirectory()
        self.root = Path(self.temporary.name)
        self.asset = self.root / 'assets/audio/alphabet'
        shutil.copytree(generator.ROOT / 'assets/audio/alphabet', self.asset)

    def tearDown(self):
        self.temporary.cleanup()

    def test_seven_samples_use_one_female_voice_and_explicit_indonesian(self):
        calls = []

        class Model:
            def __init__(self, **kwargs):
                self.kwargs = kwargs
                self.languages = ['id']
                self.voices = ['sofia']
                self.cfg = types.SimpleNamespace(path='test-revision')
                self.sample_rate = 24000

            def synthesize(self, text, **kwargs):
                calls.append((text, kwargs))
                return (.1 * np.sin(np.arange(12000) * .08)).astype(np.float32)

        before = {p.relative_to(self.root): p.read_bytes() for p in self.asset.rglob('*') if p.is_file()}
        with patch.object(generator, 'ROOT', self.root), patch.dict(sys.modules, {'libra_tts': types.SimpleNamespace(LibraTTS=Model)}):
            generator.generate()
        review = json.loads((self.root / 'review/alternative-audio/latest.json').read_text(encoding='utf-8'))
        self.assertEqual(len(calls), 7)
        self.assertTrue(all(kwargs == {'voice': 'sofia', 'lang': 'id', 'seed': 0} for _, kwargs in calls))
        self.assertEqual({s['id'] for s in review['samples']}, {'b', 'h', 'k', 'w', 'b-word', 'k-word', 'h-word'})
        self.assertTrue(review['productionUnchanged'])
        self.assertFalse(review['productionInstalled'])
        self.assertFalse(review['humanListeningReview'])
        for path, data in before.items():
            self.assertEqual((self.root / path).read_bytes(), data)

    def test_model_failure_stops_without_fallback_or_production_changes(self):
        def unavailable(**kwargs):
            raise RuntimeError('model unavailable')
        with patch.object(generator, 'ROOT', self.root), patch.dict(sys.modules, {'libra_tts': types.SimpleNamespace(LibraTTS=unavailable)}):
            with self.assertRaisesRegex(RuntimeError, 'model unavailable'):
                generator.generate()
        review = json.loads((self.root / 'review/alternative-audio/latest.json').read_text())
        self.assertEqual(review['status'], 'generation-stopped')
        self.assertEqual(review['samples'], [])
        self.assertTrue(review['productionUnchanged'])

    def test_human_import_requires_permission_and_female_indonesian_speaker(self):
        valid = {'speaker': 'Pengajar', 'gender': 'Female', 'locale': 'id-ID',
                 'license': 'Permission for BacaTepat distribution', 'recordingPermission': True,
                 'licenseEvidence': 'permission.txt'}
        human.validate_metadata(valid)
        for key, bad in [('gender', 'Male'), ('locale', 'en-US'), ('recordingPermission', False), ('licenseEvidence', '')]:
            with self.assertRaises(ValueError):
                human.validate_metadata(dict(valid, **{key: bad}))

    def test_human_import_rejects_missing_or_ambiguous_recordings(self):
        catalog = json.loads((self.asset / 'catalog.json').read_text())
        inputs = self.root / 'recordings'
        inputs.mkdir()
        with self.assertRaisesRegex(ValueError, 'exactly one'):
            human.sources(inputs, catalog)
        for clip in catalog['clips'].values():
            target = inputs / Path(clip['path']).relative_to('assets/audio/alphabet')
            target.parent.mkdir(exist_ok=True)
            shutil.copyfile(self.root / clip['path'], target)
        self.assertEqual(len(human.sources(inputs, catalog)), 52)
        (inputs / 'letters/a.wav').write_bytes(b'not accepted as an extra source')
        with self.assertRaisesRegex(ValueError, 'exactly one'):
            human.sources(inputs, catalog)


if __name__ == '__main__':
    unittest.main()
