import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/features/student/student_question_text.dart';

void main() {
  test('audio stimuli never display phoneme transcripts as hints', () {
    for (final letter in ['b', 'm', 'i', 's', 'p']) {
      expect(
        studentStimulus('Bunyi yang terdengar: /$letter/.', 'multiple_choice'),
        'Dengarkan bunyinya, lalu pilih huruf yang sesuai.',
      );
    }
    expect(
      studentStimulus('Ibu membaca buku.', 'audio_comprehension'),
      'Dengarkan rekaman, lalu pilih jawaban yang sesuai.',
    );
    expect(studentStimulus('Lihat gambar apel.', 'multiple_choice'), 'Lihat gambar apel.');
  });
}
