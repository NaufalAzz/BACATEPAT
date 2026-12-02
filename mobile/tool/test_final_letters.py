import json
from pathlib import Path
import shutil
import tempfile
import unittest
from unittest.mock import patch

import generate_alternative_audio as base
import install_final_letters as final
import revise_letter_pronunciation as revision


class FinalInstallTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.root = Path(self.temp.name)
        source = base.ROOT / 'review/letter-endings/20261202T121454839217Z-revisions'
        self.review = json.loads((source / 'review.json').read_text(encoding='utf-8'))
        self.catalog = json.loads((source / 'backup/catalog.json').read_text(encoding='utf-8'))
        shutil.copytree(source, self.root / source.relative_to(base.ROOT))
        shutil.copytree(base.ROOT / 'assets/audio/alphabet', self.root / 'assets/audio/alphabet')
        for key, clip in self.catalog['clips'].items():
            shutil.copyfile(source / 'backup' / (key + '.mp3'), self.root / clip['path'])
        shutil.copyfile(source / 'backup/catalog.json', self.root / 'assets/audio/alphabet/catalog.json')
        (self.root / 'review/letter-endings/revisions-latest.json').write_text(json.dumps(self.review), encoding='utf-8')
        shutil.copyfile(base.ROOT / revision.SOURCE, self.root / 'review/letter-endings/latest.json')

    def tearDown(self):
        self.temp.cleanup()

    def install(self):
        with patch.object(base, 'ROOT', self.root), patch.object(final, 'ROOT', self.root), patch.object(revision, 'ROOT', self.root):
            final.install()

    def unchanged(self):
        for clip in self.catalog['clips'].values():
            self.assertEqual(base.sha(self.root / clip['path']), clip['sha256'])

    def test_exact_wav_choices_and_47_protected_clips_and_metadata(self):
        self.install()
        catalog = json.loads((self.root / 'assets/audio/alphabet/catalog.json').read_text(encoding='utf-8'))
        entries = {s['id']: s for s in self.review['samples']}
        self.assertEqual(catalog['letterEndingUpdate']['pending'], [])
        self.assertEqual(len(catalog['letterEndingUpdate']['approved']), 26)
        installed_review = json.loads((self.root / 'review/letter-endings/latest.json').read_text(encoding='utf-8'))
        self.assertTrue(installed_review['humanListeningReview'])
        for key, old in self.catalog['clips'].items():
            clip = catalog['clips'][key]
            self.assertEqual(base.sha(self.root / clip['path']), clip['sha256'])
            if key not in final.CHOICES:
                self.assertEqual(clip, old)
            else:
                identifier, field, digest = final.CHOICES[key]
                self.assertEqual(clip['sourceWavPath'], entries[identifier][field])
                self.assertEqual(clip['sourceWavSha256'], entries[identifier][digest])
                self.assertTrue(clip['humanListeningReview'])
                self.assertEqual(clip['approval']['sourceFormat'], field)
                self.assertEqual(clip['gainDb'], entries[identifier]['gainDb'] if key == 'e' else 0)
                reviewed = next(s for s in installed_review['samples'] if s['id'] == key)
                self.assertEqual(reviewed['normalizedInput'], entries[identifier]['normalizedInput'])
        with self.assertRaisesRegex(ValueError, 'already completed'):
            self.install()

    def test_changed_raw_e_is_refused_before_any_install(self):
        entry = next(s for s in self.review['samples'] if s['id'] == 'e-revision-1')
        (self.root / entry['rawPath']).write_bytes(b'changed')
        with self.assertRaisesRegex(ValueError, 'Selected WAV changed'):
            self.install()
        self.unchanged()

    def test_partial_failure_restores_all_assets_and_manifests(self):
        original = final.os.replace
        count = 0
        manifests = {p: (self.root / p).read_bytes() for p in ['assets/audio/alphabet/catalog.json',
                    'review/letter-endings/latest.json', 'review/letter-endings/revisions-latest.json']}

        def fail(source, target):
            nonlocal count
            count += 1
            if count == 3:
                raise OSError('disk failure')
            original(source, target)

        with patch.object(final.os, 'replace', fail):
            with self.assertRaisesRegex(OSError, 'disk failure'):
                self.install()
        self.unchanged()
        for path, data in manifests.items():
            self.assertEqual((self.root / path).read_bytes(), data)


if __name__ == '__main__':
    unittest.main()
