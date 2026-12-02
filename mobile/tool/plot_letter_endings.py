"""Waveform/spectrogram evidence for all letters and the five listening comparisons."""
import json
from pathlib import Path

import matplotlib
matplotlib.use('Agg')
import matplotlib.pyplot as plt
import numpy as np
import soundfile as sf

from audit_letter_endings import ROOT
from generate_alternative_audio import sha


def panel(axes, path, title, voiced_end):
    audio, rate = sf.read(path, dtype='float32')
    times = np.arange(len(audio)) / rate
    axes[0].plot(times[::4], audio[::4], color='#1d6253', linewidth=.45)
    axes[0].set(title=title, ylabel='Amplitude', ylim=(-.6, .6))
    axes[1].specgram(audio, NFFT=512, Fs=rate, noverlap=392, cmap='magma', vmin=-110, vmax=-30)
    axes[1].set(xlabel='Seconds', ylabel='Frequency (Hz)', ylim=(0, 8000))
    for ax in axes:
        ax.set_xlim(0, len(audio) / rate)
        if voiced_end is not None:
            ax.axvline(voiced_end, color='#cf541c', linewidth=1, linestyle='--')


def main():
    base = ROOT / 'review/letter-endings'
    audit = json.loads((base / 'audit.json').read_text())
    plots = base / 'plots'
    plots.mkdir(exist_ok=True)
    gallery = []
    for key, record in audit['letters'].items():
        figure, axes = plt.subplots(2, 1, figsize=(10, 4.8), layout='constrained')
        panel(axes, ROOT / record['rawPath'], key.upper() + ' raw model: ' + record['input'], record['raw']['lastVoicedEnd'])
        figure.savefig(plots / (key + '.png'), dpi=125)
        plt.close(figure)
        gallery.append(f'<figure><img loading="lazy" src="plots/{key}.png" alt="Waveform and spectrogram {key.upper()}"><figcaption>{key.upper()} — raw model; marker indicates the last high-periodicity frame, not a safe trim point.</figcaption></figure>')
    review = json.loads((base / 'latest.json').read_text(encoding='utf-8'))
    folder = (ROOT / review['samples'][0]['path']).parent
    for entry in review['samples']:
        entry.setdefault('style', 'default')
        entry.setdefault('letterId', entry['id'])
        figure, axes = plt.subplots(2, 2, figsize=(12, 5), layout='constrained')
        panel(axes[:, 0], ROOT / entry['beforeRawPath'], 'Before: ' + entry['originalInput'], entry['beforeAnalysis']['lastVoicedEnd'])
        panel(axes[:, 1], ROOT / entry['rawPath'], 'Candidate: ' + entry['input'] + ' / ' + entry['style'], entry['afterAnalysis']['lastVoicedEnd'])
        for ax in axes.flat:
            ax.set_xlim(0, max(entry['beforeAnalysis']['duration'], entry['afterAnalysis']['duration']))
        plot = folder / (entry['id'] + '-comparison.png')
        figure.savefig(plot, dpi=125)
        plt.close(figure)
        entry['plotPath'] = plot.relative_to(ROOT).as_posix()
        entry['plotSha256'] = sha(plot)
    review['criteria'] = ['Nama huruf bulat dan diucapkan sekali', 'Tidak ada bunyi h/ah atau hembusan berlebih di akhir',
                          'Vokal/fonem akhir tetap utuh, tidak terpotong', 'Timbre, pitch dan tempo Sofia tetap sesuai']
    data = json.dumps(review, ensure_ascii=False, indent=2) + '\n'
    (base / 'latest.json').write_text(data, encoding='utf-8')
    (folder / 'review.json').write_text(data, encoding='utf-8')
    (base / 'waveforms.html').write_text('<!doctype html><html lang="en"><meta name="viewport" content="width=device-width"><title>26 raw letter endings</title><style>body{max-width:1100px;margin:auto;padding:20px;font:17px system-ui}img{max-width:100%;height:auto}figure{margin:24px 0}</style><h1>26 raw letter endings</h1><p>Acoustic evidence only. Periodicity loss is not proof of an unwanted phoneme. Orange markers are not cutting instructions.</p>' + ''.join(gallery) + '</html>', encoding='utf-8')
    print('26 raw plots and', len(review['samples']), 'before/after spectrograms written; production untouched.')


if __name__ == '__main__':
    main()
