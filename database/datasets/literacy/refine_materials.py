"""Build a repeatable presentation/content overlay for existing material IDs."""
import json
from pathlib import Path

ROOT = Path(__file__).parent
items = json.loads((ROOT / 'materials.json').read_text(encoding='utf-8'))['items']
source = {item['dataset_id']: item['payload'] for item in items}

def stages(blocks):
    labels = (['Pahami dulu', 'Lihat contoh', 'Coba membaca', 'Periksa bacaan']
              if len(blocks) == 4 else ['Sebelum menonton', 'Video pembelajaran', 'Coba setelah menonton'])
    return [{**block, 'keterangan': block.get('keterangan') or label}
            for block, label in zip(blocks, labels)]

legacy = {
    900501: ['mat-001', 'mat-006'], 900502: ['mat-006', 'mat-007'],
    900503: ['mat-011'], 900504: ['mat-014'],
    900505: ['mat-021', 'mat-022'], 900506: ['mat-029', 'mat-030'],
    900507: ['mat-031', 'mat-032'], 900508: ['mat-034', 'mat-036'],
    900509: ['mat-015', 'mat-016'], 900510: ['mat-026', 'mat-027'],
    900511: ['mat-033', 'mat-035'], 900512: ['mat-002', 'mat-010'],
}
demonstrations = {
    900501: 'Dengarkan nama huruf a, lalu cari tulisan a pada apel. Ulangi dengan b pada buku. Nama huruf dan bunyi awal kata perlu dibedakan saat membaca.',
    900502: 'Pada buku, huruf pertama adalah b dan huruf terakhir adalah u. Pada sapi, huruf pertama s dan huruf terakhir i. Tunjuk kedua ujung kata sebelum menyebutkannya.',
    900503: 'Baca ba, bi, bu, be, bo secara berurutan. Lalu temukan bagian itu pada ba-ju, bi-bir, bu-ku, be-bek, dan bo-la. Setiap pasangan dimulai dengan b, tetapi vokalnya berubah.',
    900504: 'Baca ka, ki, ku, ke, ko secara berurutan. Temukan penggalan awal pada ka-ki, ki-ta, ku-da, ke-ju, dan ko-pi. Perhatikan vokal setelah k.',
    900505: 'Lihat meja di sekitarmu. Baca kata buku dan pensil, lalu tunjuk benda yang cocok. Jika bendanya tidak ada, bayangkan kegunaannya dan ceritakan.',
    900506: 'Baca bo-la. Jika huruf terakhir hilang, tertulis bo-l. Lengkapi dengan a, lalu baca kata utuhnya kembali. Periksa semua huruf, bukan hanya huruf pertama.',
    900507: 'Pada kalimat Rani membaca buku, Rani adalah pelaku, membaca adalah kegiatan, dan buku adalah benda yang dibaca. Akhiri dengan jeda pada tanda titik.',
    900508: 'Mula-mula Dika mengambil sapu. Lalu Dika menyapu lantai. Kata mula-mula dan lalu membantu kita mengikuti urutan kegiatan.',
    900509: 'Bandingkan bo-la yang memiliki dua penggalan dan se-pa-tu yang memiliki tiga. Tepuk sekali untuk setiap penggalan sebelum membaca kata utuh.',
    900510: 'Baca apel, mangga, dan pisang. Ketiganya nama buah, tetapi jumlah huruf dan susunan bunyinya berbeda. Pilih satu buah dan sebutkan huruf awalnya.',
    900511: 'Baca: Ayah memasak. Apa yang dilakukan Ayah? Jawab dengan mencari kata memasak dalam kalimat, bukan menebak dari gambar.',
    900512: 'Baca b pada buku dan d pada dadu. Perhatikan bentuk huruf serta kata tempat huruf itu berada. Ucapkan nama huruf sekali, lalu baca katanya.',
}

drafts = {item['dataset_id']: {'title': item['payload']['judul'],
    'blocks': stages(item['payload']['blok'])} for item in items}
active = {}
for material_id, refs in legacy.items():
    blocks = []
    for ref in refs:
        candidate = stages(source[ref]['blok'])
        if blocks:
            # Continue with a second worked example, then a single exercise and check.
            candidate[0]['keterangan'] = 'Selangkah lebih jauh'
            candidate[1]['keterangan'] = 'Bandingkan contoh'
            blocks += candidate[:2]
        else:
            blocks += candidate[:2]
    last = stages(source[refs[-1]]['blok'])
    blocks.append({'jenis': 'text', 'teks': demonstrations[material_id],
                   'keterangan': 'Lihat pola', 'atribusi': 'Contoh orisinal BACATEPAT.'})
    blocks += last[2:]
    active[str(material_id)] = {'source_ids': refs, 'blocks': blocks,
        'objectives': source[refs[-1]]['tujuan'],
        'estimated_minutes': 12 if len(refs) > 1 else 8}

output = {'dataset': 'bacatepat-material-refinement-v1', 'drafts': drafts, 'active': active}
from enrich_materials import enrich
output = enrich(output)
(ROOT / 'material_refinements.json').write_text(
    json.dumps(output, ensure_ascii=False, indent=2) + '\n', encoding='utf-8')
print(f"Prepared {len(drafts)} draft refinements and {len(active)} active refinements.")
