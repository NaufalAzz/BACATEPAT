"""Capture remaining overlays and teacher-to-student evaluation using demo UI."""
import json
import time

from capture_mobile_screens import Capture, OUT


def main():
    previous = json.loads((OUT / 'manifest.json').read_text(encoding='utf-8'))
    c = Capture()
    c.records, c.failures = previous['screenshots'], previous['failures']
    pages = {p['id']: p for p in c.inventory}

    def expect(label):
        for _ in range(30):
            if any(label.lower() in t['text'].lower() for t in c.state()['texts']): return
            scroll = c.main_scroll()
            if not scroll or scroll['offset'] >= scroll['max'] - 1: break
            c.move(scroll['id'], min(scroll['max'], scroll['offset'] + scroll['viewport'] * .65))
        raise RuntimeError('Expected state not rendered: ' + label)

    def perform(identifier, name, action, argument=None, full=True):
        if any(r['file'].endswith('/' + name + '.png') for r in c.records) and not any(f['capture'] == name for f in c.failures):
            return
        c.attempt(pages[identifier], name, action, argument, full, name.split('-', 1)[1])
        if any(r['file'].endswith('/' + name + '.png') for r in c.records):
            c.failures = [f for f in c.failures if f['capture'] != name]
            c.save()

    def fill(label, value):
        c.tap(label)
        c.call('Input.dispatchKeyEvent', {'type': 'keyDown', 'key': 'a', 'code': 'KeyA', 'windowsVirtualKeyCode': 65, 'modifiers': 2})
        c.call('Input.dispatchKeyEvent', {'type': 'keyUp', 'key': 'a', 'code': 'KeyA', 'windowsVirtualKeyCode': 65, 'modifiers': 2})
        c.call('Input.insertText', {'text': value})
        time.sleep(.15)

    try:
        perform('G9', '28-ubah-soal', lambda: (c.tap('Aksi soal'), c.tap('Edit soal'), expect('Edit soal')), full=False)
        perform('G9', '39-menu-aksi-soal', lambda: (c.tap('Aksi soal'), expect('Hapus soal')), full=False)
        perform('G16', '29-pilih-periode-laporan', lambda: (c.tap('#report-period'), expect('Pilih periode laporan')), full=False)
        perform('G14', '27-pilih-rekomendasi', lambda: (c.tap('Ganti rekomendasi'), expect('Pilih Materi Rekomendasi')), argument=1, full=False)
        perform('G14', '30-alasan-rekomendasi', lambda: (c.tap('Ganti rekomendasi'), c.tap('Suku kata ba bi bu be bo'), expect('Alasan perubahan')), argument=1, full=False)
        perform('G8', '31-generator-materi-hasil', lambda: (c.tap('Buat draf simulasi'), time.sleep(1), expect('Draf untuk ditinjau (1)')))
        perform('G10', '32-generator-soal-hasil', lambda: (c.tap('#generate-question'), c.go(pages['G10']), expect('Lengkapi / edit')))
        perform('S6', '32-latihan-jawaban-belum-tepat', lambda: (c.tap('#exercise-answer-1'), expect('Tidak apa-apa')), argument=1)
        perform('S4', '33-latihan-filter-kata', lambda: c.tap('Kata'))
        perform('S6', '34-latihan-kata', lambda: expect('Soal'), argument=3)
        perform('S6', '35-latihan-kalimat', lambda: None, argument=4)

        c.go(pages['G13'])
        fill('Nilai ketepatan', '85')
        fill('Nilai kelancaran', '80')
        fill('#evaluation-comment', 'Bacaanmu sudah jelas. Pertahankan semangat belajarnya.')
        fill('#evaluation-advice', 'Berlatih membaca kata sederhana selama lima menit setiap hari.')
        # Blur the form before capture; no real microphone or backend is involved.
        c.call('Input.dispatchKeyEvent', {'type': 'keyDown', 'key': 'Tab', 'code': 'Tab', 'windowsVirtualKeyCode': 9})
        c.call('Input.dispatchKeyEvent', {'type': 'keyUp', 'key': 'Tab', 'code': 'Tab', 'windowsVirtualKeyCode': 9})
        c.snap('40-evaluasi-form-terisi', 'Evaluasi guru: form penilaian demo terisi')
        c.tap('#save-evaluation')
        c.go(pages['G13'])
        c.tap('Andi Pratama')
        expect('Evaluasi Guru tersimpan')
        time.sleep(3)
        c.snap('41-evaluasi-tersimpan', 'Evaluasi guru: penilaian tersimpan dalam RAM demo')
        c.go(pages['S8'])
        expect('Hasil membaca kata')
        c.snap('36-evaluasi-sudah-dinilai', 'Evaluasi siswa: hasil penilaian guru demo')
        c.tap('Hasil membaca kata')
        expect('Pesan guru')
        c.snap('37-detail-evaluasi-dialog', 'Evaluasi siswa: rincian penilaian guru', full=False)
        c.failures = [f for f in c.failures if f['capture'] != 'dialog-flow']
    except Exception as error:
        c.failures.append({'id': 'STATE', 'path': c.page['path'], 'role': c.page['role'], 'title': 'State dialog/evaluasi', 'capture': 'dialog-flow', 'reason': str(error)})
        print('DIALOG FLOW STOPPED', error, flush=True)
        (OUT / 'dialog-flow-last.json').write_text(json.dumps(c.state(), ensure_ascii=False, indent=2), encoding='utf-8')
    finally:
        c.records = list({r['file']: r for r in c.records}.values())
        c.close()


if __name__ == '__main__':
    main()
