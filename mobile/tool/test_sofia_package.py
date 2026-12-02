import json
from pathlib import Path
import shutil
import tempfile
import unittest
from unittest.mock import patch

import generate_alternative_audio as base
import generate_sofia_alphabet as generator


class PackageTests(unittest.TestCase):
    def setUp(self):
        self.temporary = tempfile.TemporaryDirectory()
        self.root = Path(self.temporary.name)
        shutil.copytree(base.ROOT / 'assets/audio/alphabet', self.root / 'assets/audio/alphabet')
        self.folder = self.root / 'review/package'
        with patch.object(base, 'ROOT', self.root):
            self.catalog, self.saved = base.snapshot(self.folder)
        self.report = {'productionSnapshot': self.saved, 'modelRevision': 'a' * 40,
                       'generatorVersion': 'test', 'productionInstalled': False,
                       'approvedSamples': {'samples': [{'id': key} for key, _ in base.SAMPLES]}, 'clips': {}}
        for key, clip in self.catalog['clips'].items():
            source = self.folder / (key + '.mp3')
            source.write_bytes((self.root / clip['path']).read_bytes() + b'test-package')
            self.report['clips'][key] = dict(clip, voice='sofia', provider='Libra-TTS', modelLanguage='id',
                                              stagedPath=source.relative_to(self.root).as_posix(), sha256=base.sha(source))

    def tearDown(self):
        self.temporary.cleanup()

    def test_input_mapping_preserves_approved_seven_and_all_52_targets(self):
        texts = generator.inputs(self.catalog)
        self.assertEqual(len(texts), 52)
        for key, text in base.SAMPLES:
            self.assertEqual(texts[key], text)
        self.assertEqual(texts['q'], 'ki.')
        self.assertEqual(texts['x'], 'eks.')

    def test_gain_is_bounded_and_respects_peak_headroom(self):
        for active, peak in [(-40, -20), (-24, -4), (-15, -2)]:
            gain = generator.gain_for({'activeRmsDbfs': active, 'peakDbfs': peak})
            self.assertLessEqual(abs(gain), 6)
            self.assertLessEqual(peak + gain, -3)

    def test_generation_requires_recorded_user_approval_before_staging(self):
        accepted = json.loads(generator.APPROVED.read_text(encoding='utf-8'))
        accepted['userApproved'] = False
        path = self.root / 'unapproved.json'
        path.write_text(json.dumps(accepted), encoding='utf-8')
        with patch.object(generator, 'ROOT', self.root), patch.object(generator, 'APPROVED', path):
            with self.assertRaisesRegex(ValueError, 'Approved Sofia sample profile changed'):
                generator.generate()

    def test_install_replaces_complete_package_and_catalog_with_new_fingerprints(self):
        with patch.object(base, 'ROOT', self.root), patch.object(generator, 'ROOT', self.root):
            generator.install(self.folder, self.report, self.catalog)
        self.assertTrue(self.report['productionInstalled'])
        catalog = json.loads((self.root / 'assets/audio/alphabet/catalog.json').read_text(encoding='utf-8'))
        self.assertEqual(catalog['voice'], 'sofia')
        self.assertFalse(catalog['humanListeningReview'])
        for clip in catalog['clips'].values():
            self.assertEqual(base.sha(self.root / clip['path']), clip['sha256'])

    def test_mid_install_failure_restores_all_assets_and_catalog(self):
        original = generator.os.replace
        count = 0

        def interrupted(source, destination):
            nonlocal count
            count += 1
            if count == 3:
                raise OSError('simulated disk failure')
            original(source, destination)

        with patch.object(base, 'ROOT', self.root), patch.object(generator, 'ROOT', self.root), patch.object(generator.os, 'replace', interrupted):
            with self.assertRaisesRegex(OSError, 'simulated disk failure'):
                generator.install(self.folder, self.report, self.catalog)
            self.assertTrue(base.unchanged(self.saved))
        self.assertFalse(self.report['productionInstalled'])


if __name__ == '__main__':
    unittest.main()
