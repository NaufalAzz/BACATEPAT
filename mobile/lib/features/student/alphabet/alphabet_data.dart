enum AlphabetCategory { vowel, consonant }

enum AlphabetFilter {
  all('Semua'),
  vowels('Vokal'),
  consonants('Konsonan');

  const AlphabetFilter(this.label);
  final String label;

  List<AlphabetLetter> get letters => alphabetLetters
      .where(
        (letter) => switch (this) {
          all => true,
          vowels => letter.category == AlphabetCategory.vowel,
          consonants => letter.category == AlphabetCategory.consonant,
        },
      )
      .toList(growable: false);
}

class AlphabetLetter {
  const AlphabetLetter({
    required this.id,
    required this.uppercase,
    required this.lowercase,
    required this.pronunciation,
    required this.category,
    required this.exampleWord,
    this.audioPath,
  });

  final String id;
  final String uppercase;
  final String lowercase;
  final String pronunciation;
  final AlphabetCategory category;
  final String exampleWord;
  // Voice metadata and asset availability are checked in the audio catalog.
  final String? audioPath;
}

final List<AlphabetLetter> alphabetLetters = List.unmodifiable(
  [
    ('A', 'A', 'Apel'),
    ('B', 'Be', 'Buku'),
    ('C', 'Ce', 'Cicak'),
    ('D', 'De', 'Dadu'),
    ('E', 'E', 'Ember'),
    ('F', 'Ef', 'Foto'),
    ('G', 'Ge', 'Gajah'),
    ('H', 'Ha', 'Hujan'),
    ('I', 'I', 'Ikan'),
    ('J', 'Je', 'Jeruk'),
    ('K', 'Ka', 'Kucing'),
    ('L', 'El', 'Lampu'),
    ('M', 'Em', 'Mangga'),
    ('N', 'En', 'Nanas'),
    ('O', 'O', 'Obat'),
    ('P', 'Pe', 'Pisang'),
    ('Q', 'Ki', 'Qari'),
    ('R', 'Er', 'Roti'),
    ('S', 'Es', 'Sapi'),
    ('T', 'Te', 'Topi'),
    ('U', 'U', 'Ular'),
    ('V', 'Ve', 'Vas'),
    ('W', 'We', 'Wortel'),
    ('X', 'Eks', 'Xilofon'),
    ('Y', 'Ye', 'Yoyo'),
    ('Z', 'Zet', 'Zebra'),
  ].map(
    (item) => AlphabetLetter(
      id: item.$1.toLowerCase(),
      uppercase: item.$1,
      lowercase: item.$1.toLowerCase(),
      pronunciation: item.$2,
      category: 'AEIOU'.contains(item.$1)
          ? AlphabetCategory.vowel
          : AlphabetCategory.consonant,
      exampleWord: item.$3,
      audioPath: 'assets/audio/alphabet/letters/${item.$1.toLowerCase()}.mp3',
    ),
  ),
);
