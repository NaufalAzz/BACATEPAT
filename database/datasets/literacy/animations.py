"""Structured teaching steps for the twelve published literacy lessons."""

def step(caption, parts, focus):
    return {'caption': caption, 'parts': parts.split('|'), 'focus': focus}

lessons = {
    900501: ('huruf', 'Temukan huruf pertama', [
        step('Baca kata sapu dari kiri ke kanan.', 's|a|p|u', 0),
        step('Huruf paling kiri pada sapu adalah s.', 's|a|p|u', 0),
        step('Bandingkan: bola dimulai dengan b.', 'b|o|l|a', 0)]),
    900502: ('huruf', 'Temukan huruf akhir', [
        step('Baca kata ikan dari kiri ke kanan.', 'i|k|a|n', 0),
        step('Huruf terakhir ikan adalah n.', 'i|k|a|n', 3),
        step('Kata ikut berakhir dengan t.', 'i|k|u|t', 3)]),
    900503: ('suku_kata', 'Satukan suku kata', [
        step('Baca suku kata ba.', 'ba|ju', 0),
        step('Lanjutkan dengan ju.', 'ba|ju', 1),
        step('Satukan ba dan ju menjadi baju.', 'ba|ju|baju', 2)]),
    900504: ('suku_kata', 'Perhatikan vokal setelah k', [
        step('Huruf k dan a membentuk ka.', 'k|a|ka', 2),
        step('Baca ka lalu ki.', 'ka|ki', 0),
        step('Satukan ka dan ki menjadi kaki.', 'ka|ki|kaki', 2)]),
    900505: ('kata', 'Kata dan kegunaannya', [
        step('Buku memuat tulisan atau gambar.', 'bu|ku|buku', 2),
        step('Pensil digunakan untuk menulis.', 'pen|sil|pensil', 2),
        step('Mata digunakan untuk melihat.', 'ma|ta|mata', 2)]),
    900506: ('kata', 'Pilih kata sesuai kalimat', [
        step('Baca kalimat: Aku minum dari gelas.', 'Aku|minum|dari|gelas', 1),
        step('Air adalah benda yang dapat diminum.', 'air|minum', 0),
        step('Kata air melengkapi makna kalimat.', 'Aku|minum|air', 2)]),
    900507: ('kalimat', 'Kenali pelaku dan kegiatan', [
        step('Baca siapa yang ada dalam kalimat.', 'Rani|membaca|buku.', 0),
        step('Rani melakukan kegiatan membaca.', 'Rani|membaca|buku.', 1),
        step('Buku adalah benda yang dibaca.', 'Rani|membaca|buku.', 2)]),
    900508: ('kalimat', 'Ikuti urutan kegiatan', [
        step('Mula-mula Dika mengambil sapu.', 'Dika|mengambil|sapu.', 1),
        step('Lalu Dika menyapu lantai.', 'Dika|menyapu|lantai.', 1),
        step('Kata lalu menandai kegiatan berikutnya.', 'mengambil|lalu|menyapu', 1)]),
    900509: ('suku_kata', 'Penggalan kata panjang', [
        step('Bo-la mempunyai dua suku kata.', 'bo|la', 0),
        step('Se-pa-tu mempunyai tiga suku kata.', 'se|pa|tu', 1),
        step('Baca setiap bagian sebelum menyatukannya.', 'se|pa|tu|sepatu', 3)]),
    900510: ('kata', 'Kenali nama buah', [
        step('Baca nama buah pertama.', 'apel|mangga|pisang', 0),
        step('Nama buah kedua adalah mangga.', 'apel|mangga|pisang', 1),
        step('Nama buah ketiga adalah pisang.', 'apel|mangga|pisang', 2)]),
    900511: ('kalimat', 'Cari jawaban dalam bacaan', [
        step('Baca kegiatan Ayah.', 'Ayah|memasak.', 1),
        step('Pertanyaan: Apa yang dilakukan Ayah?', 'Apa|yang|dilakukan|Ayah?', 2),
        step('Jawab dari kalimat: Ayah memasak.', 'Ayah|memasak.', 1)]),
    900512: ('huruf', 'Bandingkan bentuk huruf', [
        step('B dan b adalah pasangan kapital dan kecil.', 'B|b', 1),
        step('Buku dimulai dengan b.', 'b|u|k|u', 0),
        step('Dadu dimulai dengan d; bentuknya berbeda.', 'd|a|d|u', 0)]),
}

for index, word in enumerate(('buku', 'pensil', 'mata')):
    lessons[900505][2][index]['illustration'] = word
for material_id, index, word in ((900501, 0, 'sapu'), (900502, 0, 'ikan'),
                                 (900507, 2, 'buku'), (900508, 0, 'sapu'),
                                 (900509, 0, 'bola'), (900510, 0, 'apel'),
                                 (900512, 1, 'buku')):
    lessons[material_id][2][index]['illustration'] = word
lessons[900505][2][0]['audio_path'] = 'assets/audio/alphabet/words/b.mp3'
lessons[900512][2][0]['audio_path'] = 'assets/audio/alphabet/letters/b.mp3'
lessons[900512][2][1]['audio_path'] = 'assets/audio/alphabet/words/b.mp3'

def block(material_id):
    kind, title, steps = lessons[material_id]
    return {'jenis': 'animation', 'animation_type': kind, 'keterangan': title,
            'steps': steps, 'atribusi': 'Animasi pembelajaran orisinal BACATEPAT berdasarkan materi ini.'}
