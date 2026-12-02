import array
import hashlib
import json
import math
from pathlib import Path
import tempfile
import unittest
from unittest.mock import AsyncMock, patch
import wave

from audit_alphabet_quality import ROOT, measure
from repair_alphabet_audio import prepare
import repair_alphabet_audio as repair


def wav(path, samples):
    with wave.open(str(path), 'wb') as output:
        output.setnchannels(1)
        output.setsampwidth(2)
        output.setframerate(24000)
        output.writeframes(array.array('h', samples).tobytes())


class QualityTests(unittest.TestCase):
    def test_padding_and_gain_keep_headroom_without_clipping(self):
        with tempfile.TemporaryDirectory() as temporary:
            source, target = Path(temporary) / 'source.wav', Path(temporary) / 'result.mp3'
            wav(source, [0] * 12000 + [round(1800 * math.sin(i * 2 * math.pi * 300 / 24000))
                                     for i in range(12000)] + [0] * 24000)
            metrics, processing = prepare(source, target)
            self.assertLess(metrics['leadingSilenceSeconds'], .3)
            self.assertLess(metrics['trailingSilenceSeconds'], .4)
            self.assertEqual(metrics['clippedSamples'], 0)
            self.assertLessEqual(processing['gainDb'], 6)

    def test_silent_sample_is_rejected(self):
        with tempfile.TemporaryDirectory() as temporary:
            source, target = Path(temporary) / 'source.wav', Path(temporary) / 'result.mp3'
            wav(source, [0] * 24000)
            with self.assertRaisesRegex(ValueError, 'Silent'):
                prepare(source, target)
            self.assertFalse(target.exists())

    def test_audit_flags_clipping_and_abrupt_discontinuities(self):
        with tempfile.TemporaryDirectory() as temporary:
            source = Path(temporary) / 'clipped.wav'
            wav(source, [32767, -32768] * 12000)
            result = measure(source)
            self.assertIn('clipping', result['flags'])
            self.assertIn('large-discontinuities-review', result['flags'])

    def test_archived_backups_survive_and_complete_sofia_package_has_new_fingerprints(self):
        review = json.loads((ROOT / 'review/audio-quality/latest.json').read_text(encoding='utf-8'))
        catalog = json.loads((ROOT / 'assets/audio/alphabet/catalog.json').read_text(encoding='utf-8'))
        self.assertEqual(len(review['samples']), 24)
        self.assertEqual({e['rate'] for e in review['samples']}, {'+0%', '-5%', '-10%'})
        for key, old in review['old'].items():
            self.assertEqual(hashlib.sha256((ROOT / old['path']).read_bytes()).hexdigest(), old['sha256'])
            current = catalog['clips'][key]
            self.assertEqual(current['humanListeningReview'], key in catalog.get('letterEndingUpdate', {}).get('approved', []))
            actual = hashlib.sha256((ROOT / current['path']).read_bytes()).hexdigest()
            self.assertEqual(actual, current['sha256'])
            self.assertNotEqual(actual, old['sha256'])
            self.assertEqual(current['voice'], 'sofia')
            self.assertEqual(current['modelLanguage'], 'id')


class ServiceFailureTests(unittest.IsolatedAsyncioTestCase):
    async def test_quiet_clip_service_failure_preserves_active_package_without_retry(self):
        with tempfile.TemporaryDirectory() as temporary:
            root = Path(temporary)
            catalog = root / 'assets/audio/alphabet/catalog.json'
            catalog.parent.mkdir(parents=True)
            original = (ROOT / 'assets/audio/alphabet/catalog.json').read_bytes()
            catalog.write_bytes(original)
            review = root / 'review/audio-quality/latest.json'
            review.parent.mkdir(parents=True)
            review.write_bytes((ROOT / 'review/audio-quality/latest.json').read_bytes())
            manifest = review.read_bytes()
            (root / 'review/audio-quality-audit.json').write_text(json.dumps({
                'clips': {'z': {'flags': ['quiet-active-speech-review']}}}))
            with patch.object(repair, 'ROOT', root), \
                 patch.object(repair.edge_tts, 'list_voices', AsyncMock(side_effect=RuntimeError('HTTP 503'))) as voices, \
                 patch.object(repair.edge_tts, 'Communicate') as synthesis:
                with self.assertRaisesRegex(RuntimeError, 'HTTP 503'):
                    await repair.generate(quiet_only=True)
                voices.assert_awaited_once()
                synthesis.assert_not_called()
            self.assertEqual(catalog.read_bytes(), original)
            self.assertEqual(review.read_bytes(), manifest)


if __name__ == '__main__':
    unittest.main()
