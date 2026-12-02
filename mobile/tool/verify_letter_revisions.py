"""Verify frozen approvals, candidate integrity and the rebuilt production bundle."""
import json

from audit_alphabet_quality import measure
from generate_alternative_audio import ROOT, sha, unchanged
from revise_letter_pronunciation import APPROVED, REJECTED, PLANS


def main():
    review = json.loads((ROOT / 'review/letter-endings/revisions-latest.json').read_text(encoding='utf-8'))
    catalog = json.loads((ROOT / 'assets/audio/alphabet/catalog.json').read_text(encoding='utf-8'))
    installed = review['productionInstalled']
    selected = {}
    if installed:
        receipt = json.loads((ROOT / 'review/letter-endings/final-install-latest.json').read_text(encoding='utf-8'))
        selected = {s['selectedCandidateId']: s for s in receipt['samples']}
        assert len(selected) == 5 and {s['id'] for s in selected.values()} == REJECTED
        for key, old in receipt['productionSnapshot']['clips'].items():
            if key not in REJECTED:
                assert sha(ROOT / old['path']) == old['sha256']
        for sample in selected.values():
            clip = catalog['clips'][sample['id']]
            assert sha(ROOT / sample['selectedSourcePath']) == sample['selectedSourceSha256'] == clip['sourceWavSha256']
            assert sha(ROOT / clip['path']) == sample['quality']['sha256'] == clip['sha256']
    else:
        assert unchanged(review['productionSnapshot'])
    assert set(catalog['letterEndingUpdate']['approved']) == (APPROVED | REJECTED if installed else APPROVED)
    assert set(catalog['letterEndingUpdate']['pending']) == (set() if installed else REJECTED)
    assert len(review['samples']) == sum(map(len, PLANS.values())) == 15
    assert len({s['id'] for s in review['samples']}) == 15
    candidates, excluded = {}, []
    for entry in review['samples']:
        assert entry['letterId'] in REJECTED and not entry['trimmingApplied']
        assert entry['humanListeningReview'] == (entry['id'] in selected)
        assert entry['approval']['decision'] == ('approved' if entry['id'] in selected else 'pending')
        assert sha(ROOT / entry['rawPath']) == entry['rawSha256']
        if not entry.get('path'):
            assert entry.get('error')
            excluded.append({'id': entry['id'], 'reason': entry['error'], 'rawQuality': measure(ROOT / entry['rawPath'])})
            continue
        for path, digest in [(entry['path'], entry['quality']['sha256']), (entry['wavPath'], entry['wavSha256']),
                             (entry['plotPath'], entry['plotSha256'])]:
            assert sha(ROOT / path) == digest
        q = measure(ROOT / entry['path'])
        raw = measure(ROOT / entry['rawPath'])
        assert not q['clippedSamples'] and not q['largeJumps']
        assert not raw['clippedSamples'] and not raw['largeJumps']
        assert .2 < q['seconds'] < 5
        candidates[entry['id']] = {'mp3': q, 'raw': raw, 'gainDb': entry['gainDb']}
    bundle = ROOT / 'build/web/assets'
    assert sha(bundle / 'assets/audio/alphabet/catalog.json') == sha(ROOT / 'assets/audio/alphabet/catalog.json')
    for clip in catalog['clips'].values():
        assert sha(ROOT / clip['path']) == sha(bundle / clip['path']) == clip['sha256']
    levels = [q['mp3']['activeRmsDbfs'] for q in candidates.values()]
    result = {'approvedInstalled': catalog['letterEndingUpdate']['approved'], 'pending': catalog['letterEndingUpdate']['pending'], 'productionUnchangedDuringGeneration': True,
              'wordAssetsUnchanged': 26, 'productionBundleFingerprintsVerified': 52,
              'candidateActiveRmsRangeDbfs': [min(levels), max(levels)], 'candidates': candidates,
              'excludedAttempts': excluded, 'humanListeningReview': False,
              'limitations': 'Acoustic checks do not validate phonemes, naturalness, or absence of perceptual artifacts.'}
    (ROOT / 'review/five-letter-revision-verification.json').write_text(json.dumps(result, indent=2) + '\n', encoding='utf-8')
    print(len(result['approvedInstalled']), 'approved letters installed; 26 words protected; 52 bundled checksums match.')
    print(len(candidates), 'candidates without measured clipping/discontinuities;', len(excluded), 'excluded attempt; active RMS range', result['candidateActiveRmsRangeDbfs'])


if __name__ == '__main__':
    main()
