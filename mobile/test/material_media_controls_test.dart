import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/features/library/material_library_page.dart';

void main() {
  testWidgets('material video offers inline playback and external fallback', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body: MaterialContentBlock(
      block: {'jenis': 'youtube', 'url': 'https://www.youtube-nocookie.com/embed/GOwCWhNCkTQ'},
    ))));
    expect(find.text('Putar video di halaman'), findsOneWidget);
    expect(find.text('Tonton di YouTube'), findsOneWidget);
  });

  testWidgets('material audio control requires an actual attachment', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body: MaterialContentBlock(
      block: {'jenis': 'audio'},
    ))));
    expect(find.text('Audio materi belum tersedia.'), findsOneWidget);
    expect(find.text('Putar'), findsNothing);

    await tester.pumpWidget(const MaterialApp(home: Scaffold(body: MaterialContentBlock(
      block: {'jenis': 'audio', 'lampiran_id': 'authorized-id'},
    ))));
    expect(find.text('Putar'), findsOneWidget);
  });
}
