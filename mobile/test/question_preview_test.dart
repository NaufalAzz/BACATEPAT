import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/features/library/question_preview_page.dart';
import 'package:mobile/features/teacher/teacher_demo_store.dart';

void main() {
  test('stored structured questions expose the student answer controls', () {
    final words = questionPreviewFromApi({
      'question_type': 'word_arrangement',
      'assessment': {'jawaban': ['Ibu membaca buku']},
      'options': <Map<String, dynamic>>[],
    });
    expect(words.assessment['kata'], ['Ibu', 'membaca', 'buku']);
    final matching = questionPreviewFromApi({
      'question_type': 'matching',
      'assessment': {
        'pasangan': [
          {'kiri': 'bu', 'kanan': 'ku'},
        ],
      },
      'options': <Map<String, dynamic>>[],
    });
    expect(matching.assessment['kiri'], ['bu']);
    expect(matching.assessment['kanan'], ['ku']);
  });
  for (final type in DemoQuestion.validTypes) {
    testWidgets(
      'question preview shows $type without a student submit action',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final question = DemoQuestion(
          id: 0,
          prompt: 'Baca kata buku.',
          aspect: 'kata',
          level: 1,
          type: type,
          choices: const ['Buku', 'Bola'],
          targetText: 'Buku',
          assessment: const {
            'jawaban': ['Buku dibaca jelas'],
            'kata': ['Buku', 'dibaca', 'jelas'],
            'kiri': ['bu'],
            'kanan': ['ku'],
          },
        );
        var expansions = 0;
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: QuestionPreviewBody(
                  question: question,
                  onExpand: () => expansions++,
                ),
              ),
            ),
          ),
        );
        expect(find.text('Pratinjau siswa'), findsOneWidget);
        expect(find.text('Baca kata buku.'), findsOneWidget);
        await tester.tap(find.text('Perbesar'));
        await tester.pump();
        expect(expansions, 1);
        expect(find.textContaining('Tidak membuat jawaban'), findsOneWidget);
        if (type == 'Pilihan ganda') {
          await tester.tap(find.text('Buku').last);
          await tester.pump();
          expect(find.textContaining('Jawaban dipilih'), findsOneWidget);
          await tester.tap(find.text('Atur ulang'));
          await tester.pump();
          expect(find.textContaining('Pilih atau isi jawaban'), findsOneWidget);
        }
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('live preview clears stale choice when question changes', (
    tester,
  ) async {
    DemoQuestion draft(String prompt) => DemoQuestion(
      id: 0,
      prompt: prompt,
      aspect: 'kata',
      level: 1,
      type: 'Pilihan ganda',
      choices: const ['Buku', 'Bola'],
    );
    Future<void> show(String prompt) => tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: QuestionPreviewBody(question: draft(prompt)),
        ),
      ),
    );
    await show('Pilih kata buku.');
    await tester.tap(find.text('Buku').last);
    await tester.pump();
    expect(find.textContaining('Jawaban dipilih'), findsOneWidget);
    await show('Pilih kata bola.');
    expect(find.text('Pilih kata bola.'), findsOneWidget);
    expect(find.textContaining('Pilih atau isi jawaban'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
