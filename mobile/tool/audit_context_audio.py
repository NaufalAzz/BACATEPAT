"""Compare MP3/PCM WAV and preserve a verifiable production snapshot for review."""
import hashlib
import json
import math
from pathlib import Path

from audit_alphabet_quality import ROOT, measure
from generate_context_audio import pcm, write_wav


def compare(reference, decoded):
    if len(reference) != len(decoded):
        return {'sameLength': False, 'referenceSamples': len(reference), 'decodedSamples': len(decoded)}
    error = sum((a - b) ** 2 for a, b in zip(reference, decoded))
    energy = sum(v * v for v in reference)
    return {'sameLength': True, 'bitExact': error == 0,
            'snrDb': round(10 * math.log10(energy / error), 2) if error and energy else None}


def main():
    latest = ROOT / 'review/context-audio/latest.json'
    review = json.loads(latest.read_text(encoding='utf-8'))
    first = next(iter(review['productionSnapshot'].values()))
    folder = (ROOT / first['backupPath']).parent.parent
    wav_folder = folder / 'production-wav'
    wav_folder.mkdir(exist_ok=True)
    records = {}
    for key, clip in review['productionSnapshot'].items():
        source = ROOT / clip['path']
        assert hashlib.sha256(source.read_bytes()).hexdigest() == clip['sha256'], key
        samples = pcm(source)
        target = wav_folder / (key + '.wav')
        write_wav(target, samples)
        comparison = compare(samples, pcm(target))
        assert comparison['bitExact'], key
        records[key] = {'path': target.relative_to(ROOT).as_posix(),
                        'sha256': hashlib.sha256(target.read_bytes()).hexdigest(),
                        'sourceSha256': clip['sha256'], 'quality': measure(source),
                        'mp3ToWavComparison': comparison}
    contexts = {}
    for entry in review['samples']:
        raw = pcm(ROOT / entry['rawPath'])
        raw_wav = ROOT / entry['rawWavPath']
        entry['rawWavSha256'] = hashlib.sha256(raw_wav.read_bytes()).hexdigest()
        item = {'sourceMp3ToWav': compare(raw, pcm(raw_wav))}
        if entry.get('wavPath'):
            excerpt = ROOT / entry['wavPath']
            entry['wavSha256'] = hashlib.sha256(excerpt.read_bytes()).hexdigest()
            start, end = entry['alignment']['cutStart'], entry['alignment']['cutEnd']
            reference = raw[round(start * 24000):round(end * 24000)]
            item['extractionPcm'] = compare(reference, pcm(excerpt))
            item['extractionMp3'] = compare(reference, pcm(ROOT / entry['path']))
            assert item['extractionPcm']['bitExact'], entry['id']
        contexts[entry['id']] = item
    catalog = ROOT / 'assets/audio/alphabet/catalog.json'
    assert hashlib.sha256(catalog.read_bytes()).hexdigest() == review['catalogSha256']
    review['productionPcm'] = records
    review['decoderAudit'] = contexts
    review['productionUnchanged'] = True
    value = json.dumps(review, ensure_ascii=False, indent=2) + '\n'
    latest.write_text(value, encoding='utf-8')
    (folder / 'review.json').write_text(value, encoding='utf-8')
    print('52 production MP3/WAV pairs bit-exact; snapshot unchanged.')
    print(json.dumps(contexts, indent=2))


if __name__ == '__main__':
    main()
