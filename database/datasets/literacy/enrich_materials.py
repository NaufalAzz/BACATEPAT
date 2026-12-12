"""Add lesson recaps and related, previously verified videos to the existing overlay."""
import json
import re
from pathlib import Path
from animations import block as animation_block

ROOT = Path(__file__).parent
sources = json.loads((ROOT / 'sources.json').read_text(encoding='utf-8'))['sources']
verified = {s['id'].removeprefix('youtube-') for s in sources
            if s['id'].startswith('youtube-') and s.get('playback_verified') and s.get('embeddable')}

# Only links with a direct match to the existing lesson objective are reused.
related_video = {
    900503: 'video-006', 900504: 'video-006', 900509: 'video-006',
}

active_points = {
    900501: ['Huruf pertama berada di sisi kiri kata.', 'Sapu dimulai dengan s, sedangkan bola dimulai dengan b.', 'Baca seluruh kata setelah menemukan huruf awal.'],
    900502: ['Huruf akhir berada di sisi kanan kata.', 'Ikan berakhir dengan n, sedangkan ikut berakhir dengan t.', 'Dua kata dapat berawal sama, tetapi berakhir berbeda.'],
    900503: ['Ba, bi, bu, be, dan bo diawali huruf b.', 'Ba dan ju membentuk baju; bi dan ru membentuk biru.', 'Baca tiap suku kata berurutan, lalu satukan menjadi kata.'],
    900504: ['Ka, ki, ku, ke, dan ko diawali huruf k.', 'Ka-ki membentuk kaki; ku-da membentuk kuda.', 'Vokal setelah k mengubah suku kata yang dibaca.'],
    900505: ['Mata digunakan untuk melihat dan telinga untuk mendengar.', 'Tangan dapat memegang benda, sedangkan kaki membantu bergerak.', 'Baca seluruh kata sebelum mencocokkannya dengan bagian tubuh.'],
    900506: ['Kata yang tepat membuat seluruh kalimat masuk akal.', 'Air cocok untuk kalimat tentang minum dari gelas.', 'Baca bagian sebelum dan sesudah bagian kosong.'],
    900507: ['Tanda titik menutup satu kalimat berita.', 'Beri jeda singkat sebelum membaca kalimat berikutnya.', 'Kalimat “Ini tas Raka. Tas itu biru.” memiliki dua informasi.'],
    900508: ['Mula-mula, kemudian, dan akhirnya membantu menunjukkan urutan.', 'Kejadian pertama dibaca sebelum kejadian berikutnya.', 'Pada contoh Ana, mengambil kertas terjadi sebelum menggambar.'],
    900509: ['Kata panjang dapat dibagi menjadi beberapa suku kata.', 'Se-pa-tu memiliki tiga penggalan; bo-la memiliki dua.', 'Periksa bagian paling kanan sebelum menyatukan kata.'],
    900510: ['Daftar dibaca dari entri pertama sampai terakhir.', 'Pisang, jeruk, dan pepaya adalah tiga nama buah.', 'Pindahkan perhatian ke entri berikutnya agar tidak ada yang terlewat.'],
    900511: ['Pertanyaan “di mana” meminta jawaban berupa tempat.', 'Jawaban tempat harus ditemukan di dalam bacaan.', 'Dina membaca di teras; tempatnya teras, bukan tebakan lain.'],
    900512: ['Dua kata yang tampak mirip belum tentu sama.', 'Buku memiliki empat huruf, sedangkan bukti memiliki lima.', 'Bandingkan huruf dari awal hingga akhir tanpa melewatkannya.'],
}
active_examples = {
    900501: 'tas → t; meja → m; roti → r.',
    900502: 'buku: b di awal, u di akhir; sapi: s di awal, i di akhir.',
    900503: 'bu + ku → buku.',
    900504: 'ka + ki → kaki; ku + da → kuda.',
    900505: 'telinga → mendengar; mata → melihat.',
    900506: 'Ibu memotong kertas dengan gunting.',
    900507: 'Nia makan roti. Ia minum air. Jeda pada setiap titik.',
    900508: 'ambil kertas → gambar rumah → warnai gambar.',
    900509: 'ka-me-ra: ka, me, ra; bagian tengahnya me.',
    900510: 'apel → mangga → melon; mangga berada di urutan kedua.',
    900511: 'Rafi menaruh sepatu di rak dekat pintu. Tempatnya rak dekat pintu.',
    900512: 'taman dan teman berbeda pada huruf kedua: a dan e.',
}


def sentences(text):
    text = re.sub(r'^(?:Contoh dan pembahasan|Coba bersama pendamping|Periksa setelah mencoba)\s*\n', '', text.strip())
    return [s.strip() for s in re.split(r'(?<=[.!?])\s+', text) if s.strip()]


def summary_block(points, example, tip):
    lines = [f'• {point}' for point in points]
    lines.extend([f'Contoh: {example}', f'Tips: {tip}'])
    return {'jenis': 'text', 'keterangan': 'Rangkuman', 'teks': '\n'.join(lines),
            'atribusi': 'Ringkasan orisinal BACATEPAT berdasarkan isi materi ini.'}


def enrich(data):
    videos = {key: value for key, value in data['drafts'].items() if key.startswith('video-')}
    for key, material in data['drafts'].items():
        blocks = [b for b in material['blocks'] if b.get('keterangan') != 'Rangkuman']
        if key.startswith('video-'):
            payload = next(x['payload'] for x in json.loads((ROOT / 'materials.json').read_text(encoding='utf-8'))['items'] if x['dataset_id'] == key)
            first = sentences(blocks[0]['teks'])
            exercise = sentences(blocks[-1]['teks'])
            points = [payload['tujuan'], first[1] if len(first) > 1 else first[0],
                      next((s for s in exercise if len(s) > 32 and '?' not in s and not s.lower().startswith(('latihan', 'periksa', 'buat', 'sebutkan'))), exercise[0])]
            example = exercise[0].removeprefix('Latihan orisinal: ').strip()
            tip = 'Jeda video pada bagian bacaan, lalu baca contoh dengan suara sendiri.'
        else:
            intro = sentences(blocks[0]['teks'])
            worked = next((sentences(b['teks']) for b in blocks if 'contoh' in b.get('keterangan', '').lower()), [])
            points = (intro[:2] + worked[:2])[:3]
            example = worked[0] if worked else intro[-1]
            tip = 'Tunjuk setiap bagian tulisan dari kiri ke kanan sebelum membaca kata utuh.'
        blocks.append(summary_block(points, example, tip))
        material['blocks'] = blocks
    for raw_id, material in data['active'].items():
        material_id = int(raw_id)
        blocks = [b for b in material['blocks'] if b.get('keterangan') not in ('Rangkuman', 'Video pembelajaran terkait')]
        related = related_video.get(material_id)
        if related:
            source = next(b for b in videos[related]['blocks'] if b['jenis'] == 'youtube')
            video_id = source['url'].rsplit('/', 1)[-1]
            if video_id not in verified:
                raise ValueError(f'Video lacks verified playback: {related}')
            blocks.insert(0, {**source, 'keterangan': 'Video pembelajaran terkait'})
        example_index = next((i for i, b in enumerate(blocks) if b.get('keterangan') == 'Lihat contoh'), 0)
        blocks.insert(example_index + 1, animation_block(material_id))
        material['blocks'] = blocks + [summary_block(active_points[material_id], active_examples[material_id],
                                'Baca ulang contoh, lalu coba jelaskan dengan kata-katamu sendiri.')]
    return data
