import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/api/bacatepat_api.dart';
import 'package:mobile/features/student/learning_narration_button.dart';
import 'package:mobile/app/learning_route_observer.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:mobile/core/audio/audio_preferences.dart';

class FakePlayback implements NarrationPlayback {
  final events = StreamController<void>.broadcast();
  final calls = <String>[];
  @override
  Stream<void> get completed => events.stream;
  @override
  Future<void> play(Uint8List bytes) async {
    calls.add('play');
  }

  @override
  Future<void> pause() async {
    calls.add('pause');
  }

  @override
  Future<void> resume() async {
    calls.add('resume');
  }

  @override
  Future<void> stop() async {
    calls.add('stop');
  }

  @override
  Future<void> dispose() async {
    calls.add('dispose');
    await events.close();
  }
}

class FakeApi extends BacaTepatApi {
  String status = 'ready';
  String? provider;
  int requests = 0, downloads = 0;
  Completer<Map<String, dynamic>>? pending;
  bool fail = false;
  @override
  Future<Map<String, dynamic>> request(
    String path, {
    Map<String, dynamic>? body,
    String? method,
  }) async {
    requests++;
    if (fail) throw const ApiError('offline', 0);
    if (pending != null) return pending!.future;
    return {
      'data': {
        'status': status,
        'version': 'abc',
        if (provider != null) 'provider': provider,
      },
    };
  }

  @override
  Future<Uint8List> download(String path) async {
    expect(path, contains('file=1&version=abc'));
    downloads++;
    return Uint8List.fromList([1, 2]);
  }
}

void main() {
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));
  Widget screen(
    FakeApi api,
    FakePlayback player, {
    String path = 'learning-audio/material/1/content',
  }) => MaterialApp(
    navigatorObservers: [learningRouteObserver],
    home: Scaffold(
      body: LearningNarrationButton(
        path: path,
        api: api,
        playback: player,
        prominent: true,
      ),
    ),
  );

  testWidgets('stored audio supports pause resume replay without TTS', (
    tester,
  ) async {
    final api = FakeApi(), player = FakePlayback();
    await tester.pumpWidget(screen(api, player));
    await tester.tap(find.byType(InkWell).first);
    await tester.pumpAndSettle();
    expect(player.calls.where((x) => x == 'play').length, 1);
    await tester.tap(find.text('Jeda bacaan'));
    await tester.pumpAndSettle();
    expect(player.calls.last, 'pause');
    await tester.tap(find.text('Lanjutkan bacaan'));
    await tester.pumpAndSettle();
    expect(player.calls.last, 'resume');
    expect(api.downloads, 1);
    await tester.tap(find.text('Ulangi bacaan'));
    await tester.pumpAndSettle();
    expect(player.calls.where((x) => x == 'play').length, 2);
    player.events.add(null);
    await tester.pumpAndSettle();
    expect(find.text('Bacaan selesai.'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
    expect(player.calls.last, 'dispose');
  });

  testWidgets('Supertonic playback shows accessible AI disclosure', (
    tester,
  ) async {
    final api = FakeApi()..provider = 'supertonic-3', player = FakePlayback();
    await tester.pumpWidget(screen(api, player));
    await tester.tap(find.byType(InkWell).first);
    await tester.pumpAndSettle();
    expect(
      find.text(
        'Audio dihasilkan menggunakan teknologi AI. Supertonic 3 · OpenRAIL-M.',
      ),
      findsOneWidget,
    );
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
  });

  testWidgets('pending unavailable and error never download or block reading', (
    tester,
  ) async {
    final api = FakeApi(), player = FakePlayback();
    await tester.pumpWidget(screen(api, player));
    for (final status in ['pending', 'unavailable', 'error']) {
      api.status = status;
      await tester.tap(find.byType(InkWell).first);
      await tester.pumpAndSettle();
      expect(api.downloads, 0);
      expect(player.calls, isNot(contains('play')));
    }
    api.fail = true;
    await tester.tap(find.byType(InkWell).first);
    await tester.pumpAndSettle();
    expect(find.text('Audio belum dapat dimuat. Coba lagi.'), findsOneWidget);
    api.fail = false;
    api.status = 'ready';
    await tester.tap(find.byType(InkWell).first);
    await tester.pumpAndSettle();
    expect(api.downloads, 1);
  });

  testWidgets('rapid taps and navigation discard delayed audio', (
    tester,
  ) async {
    final api = FakeApi()..pending = Completer<Map<String, dynamic>>(),
        player = FakePlayback();
    await tester.pumpWidget(screen(api, player));
    await tester.tap(find.byType(InkWell).first);
    await tester.pump();
    await tester.tap(find.byType(InkWell).first);
    await tester.pump();
    expect(api.requests, 1);
    final context = tester.element(find.byType(LearningNarrationButton));
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const Scaffold(body: Text('Next')),
      ),
    );
    await tester.pumpAndSettle();
    api.pending!.complete({
      'data': {'status': 'ready', 'version': 'abc'},
    });
    await tester.pumpAndSettle();
    expect(api.downloads, 0);
    expect(player.calls, isNot(contains('play')));
  });

  testWidgets('shared focus stops the previous narration player', (
    tester,
  ) async {
    final api = FakeApi(), first = FakePlayback(), second = FakePlayback();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              LearningNarrationButton(path: 'first', api: api, playback: first),
              LearningNarrationButton(
                path: 'second',
                api: api,
                playback: second,
              ),
            ],
          ),
        ),
      ),
    );
    await tester.tap(find.byType(InkWell).at(0));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(LearningNarrationButton).at(1).hitTestable());
    await tester.pumpAndSettle();
    expect(first.calls.last, 'stop');
    expect(second.calls, contains('play'));
  });

  testWidgets(
    'automatic question reading starts once and does not restart on rebuild',
    (tester) async {
      AudioPreferences.instance.update(autoReadQuestions: true);
      final api = FakeApi(), player = FakePlayback();
      Widget page() => MaterialApp(
        home: Scaffold(
          body: LearningNarrationButton(
            key: const ValueKey('question-1'),
            path: 'learning-audio/practice/1/instruction?attempt=2',
            autoPlay: true,
            api: api,
            playback: player,
          ),
        ),
      );
      await tester.pumpWidget(page());
      await tester.pumpAndSettle();
      expect(api.requests, 1);
      expect(player.calls.where((x) => x == 'play').length, 1);
      await tester.pumpWidget(page());
      await tester.pumpAndSettle();
      expect(api.requests, 1);
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
      AudioPreferences.instance.reset();
    },
  );
}
