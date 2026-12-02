import json
import unittest

import numpy as np

from audit_letter_endings import ROOT, analyze
from generate_alternative_audio import sha
from review_letter_endings import separate_tail


class LetterEndingTests(unittest.TestCase):
    def test_continuous_vowel_release_is_never_cut(self):
        analysis = {'lastVoicedEnd': .2, 'thresholdDbfs': -45,
                    'frames': [{'start': .2 + i * .005, 'rmsDbfs': -30, 'periodicity': .1}
                               for i in range(40)]}
        self.assertIsNone(separate_tail(analysis))

    def test_only_a_separate_low_energy_gap_can_propose_a_cut(self):
        rows = [{'start': .2 + i * .005, 'rmsDbfs': -70, 'periodicity': .1} for i in range(10)]
        rows.append({'start': .25, 'rmsDbfs': -30, 'periodicity': .1})
        gap = separate_tail({'lastVoicedEnd': .2, 'thresholdDbfs': -45, 'frames': rows})
        self.assertGreater(gap['cut'], .2)
        self.assertLess(gap['cut'], .25)

    def test_no_voicing_does_not_authorize_trimming(self):
        self.assertIsNone(separate_tail({'lastVoicedEnd': None}))

    def test_periodicity_analysis_reports_noise_without_naming_a_phoneme(self):
        rate = 24000
        tone = .2 * np.sin(2 * np.pi * 240 * np.arange(4800) / rate)
        noise = np.random.default_rng(1).normal(0, .02, 4800)
        result = analyze(np.concatenate([tone, noise, np.zeros(7200)]), rate)
        self.assertLess(result['lastVoicedEnd'], .25)
        self.assertGreater(result['unvoicedTailSeconds'], .1)
        self.assertIn('listening required', result['interpretation'])

    def test_samples_and_backup_preserve_every_production_clip_and_all_words(self):
        folder = ROOT / 'review/letter-endings/20261202T113631463303Z'
        review = json.loads((folder / 'review.json').read_text(encoding='utf-8'))
        self.assertEqual({c['id'] for c in review['samples']}, {'a', 'b', 'h', 'k', 'w', 'h-clear'})
        self.assertFalse(review['productionInstalled'])
        self.assertTrue(review['productionUnchanged'])
        self.assertEqual(sha(folder / 'backup/catalog.json'), review['productionSnapshot']['catalogSha256'])
        for key, clip in review['productionSnapshot']['clips'].items():
            self.assertEqual(sha(folder / 'backup' / (key + '.mp3')), clip['sha256'])
            if key.endswith('-word'):
                self.assertEqual(sha(ROOT / clip['path']), clip['sha256'])
        self.assertEqual(len([k for k in review['productionSnapshot']['clips'] if k.endswith('-word')]), 26)
        for clip in review['samples']:
            self.assertFalse(clip['trimmingApplied'])
            self.assertEqual(clip['normalizedInput'], [clip['originalInput'].removesuffix('.')])
            self.assertEqual(sha(ROOT / clip['path']), clip['quality']['sha256'])
            self.assertEqual(sha(ROOT / clip['wavPath']), clip['wavSha256'])
            self.assertEqual(sha(ROOT / clip['rawPath']), clip['rawSha256'])
            self.assertFalse(clip['humanListeningReview'])


if __name__ == '__main__':
    unittest.main()
