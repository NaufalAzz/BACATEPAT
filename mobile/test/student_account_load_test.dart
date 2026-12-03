import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/features/student/student_demo_store.dart';

void main() {
  final store = StudentDemoStore.instance;
  tearDown(store.resetForTests);

  test('oral history with nullable question count loads after API login', () {
    Map<String, dynamic> attempt(int id, int? count, {int? answers}) => {
      'id': id,
      'attempt_number': 1,
      'student_id': 1,
      'class_id': 1,
      'material_id': 1,
      'level_snapshot': 1,
      'recommendation_id': null,
      'material_title_snapshot': 'Baca kata',
      'aspect_code': 'kata',
      'question_count': count,
      'answer_count': answers,
      'correct_count': answers == null ? null : answers - 1,
      'score': '70.00',
      'started_at': '2026-11-20 09:00:00',
      'finished_at': '2026-11-20 09:01:00',
      'completion_token': null,
    };
    store.loadAccount({
      'practice': [
        attempt(1, null, answers: 1),
        attempt(2, 5, answers: 3),
        attempt(3, null),
      ],
      'mastery': [],
      'diagnostics': [],
      'recommendations': [],
      'gaps': [],
    });
    expect(store.allPracticeHistory.map((p) => p.availableQuestionCount), [
      1,
      5,
      0,
    ]);
    expect(store.allPracticeHistory.first.score, 70);
    expect(store.allPracticeHistory[1].answeredQuestionCount, 3);
    expect(store.allPracticeHistory[1].correctCount, 2);
  });
}
