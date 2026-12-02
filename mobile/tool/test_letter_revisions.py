import json
from pathlib import Path
import shutil
import tempfile
import unittest
from unittest.mock import patch

import generate_alternative_audio as base
import revise_letter_pronunciation as revision

BACKUP = base.ROOT / 'review/letter-endings/20261202T121443792225Z-approval'


class RevisionTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.root = Path(self.temp.name)
        self.review = json.loads((BACKUP / 'source-review.json').read_text(encoding='utf-8'))
        self.before = json.loads((BACKUP / 'backup/catalog.json').read_text(encoding='utf-8'))
        shutil.copytree(base.ROOT / 'assets/audio/alphabet', self.root / 'assets/audio/alphabet')
        for key, clip in self.before['clips'].items():
            shutil.copyfile(BACKUP / 'backup' / (key + '.mp3'), self.root / clip['path'])
        shutil.copyfile(BACKUP / 'backup/catalog.json', self.root / 'assets/audio/alphabet/catalog.json')
        for entry in self.review['samples']:
            for field in ['path', 'rawPath', 'wavPath']:
                target = self.root / entry[field]
                target.parent.mkdir(parents=True, exist_ok=True)
                shutil.copyfile(base.ROOT / entry[field], target)
        for path in [self.root / revision.SOURCE, self.root / 'review/letter-endings/latest.json']:
            path.write_text(json.dumps(self.review), encoding='utf-8')

    def tearDown(self):
        self.temp.cleanup()

    def install(self):
        with patch.object(base, 'ROOT', self.root), patch.object(revision, 'ROOT', self.root):
            revision.install()

    def unchanged(self):
        for clip in self.before['clips'].values():
            self.assertEqual(base.sha(self.root / clip['path']), clip['sha256'])
        self.assertEqual((self.root / 'assets/audio/alphabet/catalog.json').read_bytes(),
                         (BACKUP / 'backup/catalog.json').read_bytes())

    def test_installs_exactly_16_retains_five_and_protects_words_and_rejected_letters(self):
        self.install()
        catalog = json.loads((self.root / 'assets/audio/alphabet/catalog.json').read_text(encoding='utf-8'))
        changed = {key for key, clip in catalog['clips'].items()
                   if base.sha(self.root / clip['path']) != self.before['clips'][key]['sha256']}
        self.assertEqual(changed, revision.APPROVED - {'a', 'b', 'h', 'k', 'w'})
        self.assertEqual(set(catalog['letterEndingUpdate']['approved']), revision.APPROVED)
        self.assertEqual(set(catalog['letterEndingUpdate']['pending']), revision.REJECTED)
        self.assertEqual(catalog['clips']['h']['style'], 'clear and informative')
        for key, clip in catalog['clips'].items():
            self.assertEqual(base.sha(self.root / clip['path']), clip['sha256'])
            self.assertEqual(clip['humanListeningReview'], key in revision.APPROVED)

    def test_tampered_approved_sample_prevents_any_change(self):
        entry = next(s for s in self.review['samples'] if s['id'] == 'd')
        (self.root / entry['path']).write_bytes(b'bad mp3')
        with self.assertRaisesRegex(ValueError, 'Approved source changed'):
            self.install()
        self.unchanged()

    def test_production_checksum_mismatch_is_not_overwritten(self):
        path = self.root / self.before['clips']['e']['path']
        path.write_bytes(b'changed')
        with self.assertRaisesRegex(ValueError, 'Production fingerprint'):
            self.install()
        self.assertEqual(path.read_bytes(), b'changed')

    def test_partial_failure_rolls_back_catalog_and_all_assets(self):
        original = revision.os.replace
        calls = 0

        def fail(source, target):
            nonlocal calls
            calls += 1
            if calls == 3:
                raise OSError('disk failure')
            original(source, target)

        with patch.object(revision.os, 'replace', fail):
            with self.assertRaisesRegex(OSError, 'disk failure'):
                self.install()
        self.unchanged()

    def test_generation_plan_is_bounded_to_five_rejected_letters(self):
        self.assertEqual(set(revision.PLANS), revision.REJECTED)
        self.assertTrue(all(1 <= len(variants) <= 3 for variants in revision.PLANS.values()))
        self.assertTrue(all(not text.endswith('.') for variants in revision.PLANS.values() for text, _ in variants))


if __name__ == '__main__':
    unittest.main()
