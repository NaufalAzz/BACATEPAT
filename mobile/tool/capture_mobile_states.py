"""Extend route captures with actual dialogs and completed demo learning flows."""
import json
import time

from capture_mobile_screens import Capture, OUT


def main():
    previous = json.loads((OUT / 'manifest.json').read_text(encoding='utf-8'))
    c = Capture()
    c.records = previous['screenshots']
    c.failures = previous['failures']
    pages = {p['id']: p for p in c.inventory}

    def perform(identifier, name, action, argument=None, full=True, expected=None):
        def act():
            action()
            if expected and not any(expected in t['text'] for t in c.state()['texts']):
                raise RuntimeError('Expected state not shown: ' + expected)
        c.attempt(pages[identifier], name, act, argument, full, name.split('-', 1)[1])
        if any(r['file'].endswith('/' + name + '.png') for r in c.records):
            c.failures = [f for f in c.failures if f['capture'] != name]
            c.save()

    def snap(name, title, full=True):
        c.snap(name, title, full)

    try:
        perform('G2', '23-menu-lainnya', lambda: c.tap('Lainnya'), full=False, expected='Menu lainnya')
        perform('G9', '28-ubah-soal', lambda: c.tap('Ubah', contains=True), full=False)
        perform('G16', '29-pilih-periode-laporan', lambda: c.tap('2026', contains=True), full=False, expected='Simpan')
        perform('G14', '30-alasan-rekomendasi', lambda: (c.tap('Ubah', contains=True), c.tap('Suku kata ba bi bu be bo')), argument=1, full=False, expected='Alasan perubahan')
        perform('G8', '31-generator-materi-hasil', lambda: (c.tap('Buat draf simulasi'), time.sleep(1.5)), expected='Draf untuk ditinjau (3)')
        perform('G10', '32-generator-soal-hasil', lambda: (c.tap('Buat draf simulasi'), time.sleep(1)), expected='Lengkapi / edit')
        perform('G10', '33-dialog-edit-draf-soal', lambda: (c.tap('Buat draf simulasi'), time.sleep(1), c.tap('Lengkapi / edit')), full=False)
        perform('G6', '34-filter-aspek-materi', lambda: c.tap('Semua aspek'), full=False)
        perform('S10', '16-profil-teks-besar', lambda: c.tap('#student-larger-text'))

        # Use another existing demo student; no consent record is modified.
        denied = dict(pages['S7'], role='siswa:3')
        c.go(denied)
        c.page = dict(pages['S7'])
        snap('17-rekaman-belum-ada-izin', 'Rekaman: akun demo tanpa persetujuan wali')

        c.go(pages['S7'])
        c.tap('#record-start')
        time.sleep(1.5)
        snap('18-rekaman-berlangsung', 'Rekaman demo: sedang merekam')
        c.tap('#record-start')
        snap('19-rekaman-siap-kirim', 'Rekaman demo: siap dikirim')
        c.tap('#record-submit')
        time.sleep(3)
        snap('20-rekaman-terkirim', 'Rekaman demo: terkirim')

        c.go(pages['S11'])
        c.tap('#letter-c')
        time.sleep(1.5)
        snap('21-kenali-huruf-c', 'Kenali Huruf: C terpilih')
        c.tap('#alphabet-example-audio')
        time.sleep(.1)
        snap('22-kenali-huruf-audio-kata', 'Kenali Huruf: pemutaran contoh kata', full=False)

        c.go(pages['S6'], 1)
        c.tap('#exercise-answer-0')
        snap('23-latihan-jawaban-dipilih', 'Latihan: jawaban dipilih')
        for _ in range(20):
            texts = {t['text'] for t in c.state()['texts']}
            if '#exercise-next' not in texts: break
            if '#exercise-answer-0' in texts: c.tap('#exercise-answer-0')
            c.tap('#exercise-next')
        if '#exercise-see-progress' not in {t['text'] for t in c.state()['texts']}:
            raise RuntimeError('Practice result not reached')
        time.sleep(3)
        snap('24-latihan-hasil', 'Latihan: hasil sesi selesai')
        c.go(pages['S9'])
        snap('25-perkembangan-setelah-latihan', 'Perkembangan: setelah latihan aktual di demo')

        c.go(pages['S3'])
        c.tap('#diagnostic-answer-0')
        snap('26-diagnostik-jawaban-dipilih', 'Diagnostik: jawaban dipilih')
        for _ in range(30):
            texts = {t['text'] for t in c.state()['texts']}
            if '#diagnostic-next' not in texts: break
            c.tap('#diagnostic-answer-0')
            c.tap('#diagnostic-next')
        if '#diagnostic-finish' not in {t['text'] for t in c.state()['texts']}:
            raise RuntimeError('Diagnostic result not reached')
        time.sleep(3)
        snap('27-diagnostik-hasil', 'Diagnostik: hasil sesi selesai')
        c.go(pages['S3'])
        snap('28-diagnostik-sudah-selesai', 'Diagnostik: tes sudah dikerjakan')
        for identifier, name, title in [
            ('S2', '29-beranda-setelah-belajar', 'Beranda: riwayat belajar terisi'),
            ('S9', '30-perkembangan-terisi', 'Perkembangan: latihan dan diagnostik terisi'),
            ('G12', '35-hasil-diagnostik-terisi', 'Hasil diagnostik: jawaban siswa demo'),
            ('G14', '36-detail-siswa-terisi', 'Detail siswa: ringkasan hasil belajar'),
            ('G15', '37-grafik-perkembangan-terisi', 'Grafik perkembangan: hasil sesi demo'),
            ('G2', '38-dashboard-setelah-belajar', 'Dashboard: hasil belajar terisi'),
        ]:
            c.go(pages[identifier], 1 if identifier in {'G12', 'G14'} else None)
            snap(name, title)
        c.go(pages['S8'])
        snap('31-evaluasi-menunggu-guru', 'Evaluasi: rekaman demo menunggu guru')
    except Exception as error:
        c.failures.append({'id': 'STATE', 'path': c.page['path'], 'role': c.page['role'], 'title': 'Rangkaian state lanjutan', 'capture': 'state-flow', 'reason': str(error)})
        print('STATE FLOW STOPPED', str(error), flush=True)
        (OUT / 'state-flow-last.json').write_text(json.dumps(c.state(), ensure_ascii=False, indent=2), encoding='utf-8')
    finally:
        c.close()


if __name__ == '__main__':
    main()
