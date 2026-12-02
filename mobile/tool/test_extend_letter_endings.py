import json
from pathlib import Path
import shutil
import tempfile
import unittest
from unittest.mock import patch

import generate_alternative_audio as base
import extend_letter_endings as extension


class ApprovalTests(unittest.TestCase):
    def setUp(self):
        self.temporary = tempfile.TemporaryDirectory()
        self.root = Path(self.temporary.name)
        self.latest = self.root / 'review/letter-endings/latest.json'
        original_latest = base.ROOT / 'review/letter-endings/20261202T121443792225Z-approval/source-review.json'
        self.review = json.loads(original_latest.read_text(encoding='utf-8'))
        self.folder = Path(self.review['samples'][0]['path']).parent
        shutil.copytree(base.ROOT / 'assets/audio/alphabet', self.root / 'assets/audio/alphabet')
        shutil.copytree(base.ROOT / self.folder, self.root / self.folder)
        backup = self.root / self.folder / 'backup'
        shutil.copyfile(backup / 'catalog.json', self.root / 'assets/audio/alphabet/catalog.json')
        for key, clip in self.review['productionSnapshot']['clips'].items():
            shutil.copyfile(backup / (key + '.mp3'), self.root / clip['path'])
        self.latest.write_bytes(original_latest.read_bytes())
        self.before = {key: clip['sha256'] for key, clip in self.review['productionSnapshot']['clips'].items()}

    def tearDown(self):
        self.temporary.cleanup()

    def install(self):
        with patch.object(base, 'ROOT', self.root), patch.object(extension, 'ROOT', self.root):
            extension.install_approved()

    def write_review(self):
        self.latest.write_text(json.dumps(self.review), encoding='utf-8')

    def unchanged(self):
        for key, clip in self.review['productionSnapshot']['clips'].items():
            self.assertEqual(base.sha(self.root / clip['path']), self.before[key])
        self.assertEqual(base.sha(self.root / 'assets/audio/alphabet/catalog.json'), self.review['productionSnapshot']['catalogSha256'])

    def test_exactly_five_approved_files_change_and_all_words_and_pending_letters_stay_identical(self):
        self.install()
        catalog = json.loads((self.root / 'assets/audio/alphabet/catalog.json').read_text(encoding='utf-8'))
        changes = {key for key, clip in catalog['clips'].items() if base.sha(self.root / clip['path']) != self.before[key]}
        self.assertEqual(changes, {'a', 'b', 'h', 'k', 'w'})
        self.assertEqual(catalog['clips']['h']['style'], 'clear and informative')
        for clip in catalog['clips'].values():
            self.assertEqual(base.sha(self.root / clip['path']), clip['sha256'])
        self.assertEqual(len(catalog['letterEndingUpdate']['pending']), 21)

    def test_new_candidate_cannot_be_promoted_by_changing_the_manifest_status(self):
        entry = next(s for s in self.review['samples'] if s['id'] == 'c')
        entry['approval'] = {'decision': 'approved', 'sha256': entry['quality']['sha256']}
        self.write_review()
        with self.assertRaisesRegex(ValueError, 'Unrecognized'):
            self.install()
        self.unchanged()

    def test_tampered_file_is_refused_before_any_production_change(self):
        entry = self.review['samples'][0]
        path = self.root / entry['path']
        path.write_bytes(path.read_bytes() + b'changed')
        with self.assertRaisesRegex(ValueError, 'changed approval'):
            self.install()
        self.unchanged()

    def test_partial_install_failure_restores_letters_and_catalog(self):
        original = extension.os.replace
        calls = 0

        def fail(source, target):
            nonlocal calls
            calls += 1
            if calls == 3:
                raise OSError('disk error')
            original(source, target)

        with patch.object(extension.os, 'replace', fail):
            with self.assertRaisesRegex(OSError, 'disk error'):
                self.install()
        self.unchanged()

    def test_legitimate_final_consonants_and_h_have_explicit_plans(self):
        self.assertEqual(extension.plan('h')[0], 'clear and informative')
        self.assertIn('fricative', extension.plan('s')[1])
        self.assertIn('sonorant', extension.plan('m')[1])
        self.assertIn('/t/', extension.plan('z')[1])
        self.assertTrue(all(not s['trimmingApplied'] for s in self.review['samples']))


if __name__ == '__main__':
    unittest.main()
