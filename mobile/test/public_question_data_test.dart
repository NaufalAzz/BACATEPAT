import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/api/public_question_data.dart';
import 'package:mobile/core/api/bacatepat_api.dart';
import 'package:mobile/features/library/youtube_url.dart';

void main() {
  test('Laravel empty public rules work for every exercise type', () {
    const types = [
      'multiple_choice', 'short_answer', 'essay', 'oral_reading',
      'audio_comprehension', 'word_arrangement', 'matching', 'true_false',
    ];
    for (final type in types) {
      expect(publicQuestionRules(<Object>[]), isEmpty, reason: type);
      expect(publicQuestionRules(null), isEmpty, reason: type);
      expect(publicQuestionRules('{}'), isEmpty, reason: type);
    }
  });

  test('populated rules survive and malformed lists fail visibly', () {
    final structured = <String, Map<String, dynamic>>{
      'multiple_choice': {},
      'short_answer': {},
      'essay': {'skor_maksimal': 100},
      'oral_reading': {'skor_maksimal': 100},
      'audio_comprehension': {'audio_id': 'clip-id'},
      'word_arrangement': {'kata': ['ba', 'ca']},
      'matching': {'kiri': ['bola'], 'kanan': ['bola']},
      'true_false': {},
    };
    for (final entry in structured.entries) {
      expect(publicQuestionRules(entry.value), entry.value, reason: entry.key);
    }
    expect(publicQuestionRules('{"audio_id":"clip-id"}')['audio_id'], 'clip-id');
    expect(() => publicQuestionRules([{'audio_id': 'clip-id'}]), throwsFormatException);
  });

  test('published video URLs normalize to real 11-character IDs', () {
    const ids = ['GOwCWhNCkTQ', '-1B08Tqg67I', 'EGZX9Gvh92M',
      'M-7QU2G0Qew', 'aaoGyXb2Qoo'];
    for (final id in ids) {
      expect(youtubeId('https://www.youtube-nocookie.com/embed/$id'), id);
      expect(youtubeId('https://www.youtube.com/watch?v=$id'), id);
    }
    expect(youtubeId('https://example.com/watch?v=GOwCWhNCkTQ'), isNull);
  });

  test('recording-consent and other 403 failures get accurate guidance', () {
    expect(
      studentRequestMessage(const ApiError('Persetujuan wali diperlukan.', 403)),
      contains('Persetujuan wali belum tersedia'),
    );
    expect(
      studentRequestMessage(const ApiError('Forbidden', 403)),
      contains('status akun'),
    );
  });
}
