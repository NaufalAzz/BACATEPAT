import 'package:mobile/app/app_session.dart';
import 'package:mobile/app/navigation_plan.dart';
import 'package:mobile/features/teacher/teacher_feature_page.dart';
import 'package:flutter/material.dart';
import 'package:mobile/features/teacher/profile/profile_page.dart';
import 'package:mobile/features/teacher/teacher_demo_store.dart';

import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mobile/core/api/bacatepat_api.dart';
import 'package:mobile/core/audio/audio_focus.dart';
import 'package:mobile/core/audio/recording_request.dart';
import 'package:mobile/core/audio/recording_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));
  for (final sample in [
    ('NotFoundError: Requested device not found', 'Mikrofon tidak tersedia'),
    ('NotAllowedError: Permission denied', 'Izin mikrofon ditolak'),
  ]) {
    test(
      'microphone error ${sample.$1} is actionable',
      () => expect(
        recordingErrorMessage(StateError(sample.$1)),
        contains(sample.$2),
      ),
    );
  }
  test(
    'microphone prompt timeout offers recovery',
    () => expect(
      recordingErrorMessage(TimeoutException('prompt')),
      contains('belum dijawab'),
    ),
  );
  testWidgets('account refresh updates an already open administration page', (
    tester,
  ) async {
    final store = TeacherDemoStore.instance;
    AppSession.startTeacher(user: 1, teacher: 1);
    final item = store.accessibleClasses.first;
    final name = item.name;
    try {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: TeacherPageBody(
              screen: NavigationPlan.teacher.firstWhere((r) => r.id == 'G5'),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      item.name = 'Kelas pembaruan QA';
      store.accountLoaded();
      await tester.pumpAndSettle();
      expect(find.text('Kelas pembaruan QA'), findsWidgets);
    } finally {
      item.name = name;
      AppSession.end();
    }
  });
  testWidgets(
    'server retention below 90 days renders without slider assertion',
    (tester) async {
      final store = TeacherDemoStore.instance;
      final original = store.audioRetentionDays;
      store.audioRetentionDays = 14;
      try {
        await tester.pumpWidget(
          const MaterialApp(home: Scaffold(body: ProfilePage())),
        );
        await tester.pump();
        expect(tester.takeException(), isNull);
      } finally {
        store.audioRetentionDays = original;
      }
    },
  );
  test(
    'PCM capture produces bounded mono 16-bit WAV with original samples',
    () {
      final pcm = Uint8List.fromList(List.generate(32000, (i) => i % 256));
      final wav = pcmWav(pcm);
      final header = ByteData.sublistView(wav);
      expect(ascii.decode(wav.sublist(0, 4)), 'RIFF');
      expect(ascii.decode(wav.sublist(8, 12)), 'WAVE');
      expect(header.getUint16(22, Endian.little), 1);
      expect(header.getUint32(24, Endian.little), 16000);
      expect(header.getUint16(34, Endian.little), 16);
      expect(header.getUint32(40, Endian.little), 32000);
      expect(wav.sublist(44), pcm);
    },
  );
  test('focus stops active source only and can return to Sofia', () async {
    final sofia = Object(), mic = Object(), unused = Object();
    final stopped = <String>[];
    LearningAudioFocus.register(sofia, () async {
      stopped.add('Sofia');
    });
    LearningAudioFocus.register(mic, () async {
      stopped.add('mic');
    });
    LearningAudioFocus.register(unused, () async {
      fail('Inactive player was stopped');
    });
    await LearningAudioFocus.claim(sofia);
    await LearningAudioFocus.claim(mic);
    await LearningAudioFocus.claim(mic);
    await LearningAudioFocus.claim(sofia);
    expect(stopped, ['Sofia', 'mic']);
    for (final owner in [sofia, mic, unused]) {
      LearningAudioFocus.unregister(owner);
    }
  });
  test('rapid focus ownership prevents superseded playback', () async {
    final old = Object(), mic = Object(), next = Object();
    final release = Completer<void>();
    LearningAudioFocus.register(old, () => release.future);
    LearningAudioFocus.register(mic, () async {});
    LearningAudioFocus.register(next, () async {});
    await LearningAudioFocus.claim(old);
    final waiting = LearningAudioFocus.claim(mic);
    await LearningAudioFocus.claim(next);
    release.complete();
    await waiting;
    expect(LearningAudioFocus.owns(mic), false);
    expect(LearningAudioFocus.owns(next), true);
    for (final owner in [old, mic, next]) {
      LearningAudioFocus.unregister(owner);
    }
  });
  test(
    'recording binds exactly one actual attempt without a fabricated score',
    () {
      const request = RecordingRequest(
        questionId: 7,
        attemptId: 9,
        targetText: 'Buku',
        diagnostic: true,
      );
      expect(request.fields, {'soal_id': '7', 'hasil_diagnostik_id': '9'});
    },
  );
  test(
    'API propagates validation message and malformed response separately',
    () async {
      final api = BacaTepatApi(
        client: MockClient(
          (request) async =>
              http.Response('{"message":"Izin wali diperlukan."}', 422),
        ),
      );
      await expectLater(
        api.request('siswa/rekaman'),
        throwsA(
          isA<ApiError>()
              .having((e) => e.status, 'status', 422)
              .having((e) => e.message, 'message', 'Izin wali diperlukan.'),
        ),
      );
      final invalid = BacaTepatApi(
        client: MockClient(
          (request) async => http.Response('<html>bad gateway</html>', 200),
        ),
      );
      await expectLater(
        invalid.request('auth/me'),
        throwsA(
          isA<ApiError>().having(
            (e) => e.message,
            'message',
            contains('tidak dapat dibaca'),
          ),
        ),
      );
    },
  );
  test(
    'API timeout and disconnected transport are recoverable errors',
    () async {
      final api = BacaTepatApi(
        timeout: const Duration(milliseconds: 10),
        client: MockClient((request) async {
          await Future<void>.delayed(const Duration(milliseconds: 20));
          return http.Response('{}', 200);
        }),
      );
      await expectLater(
        api.request('auth/me'),
        throwsA(isA<ApiError>().having((e) => e.status, 'status', 0)),
      );
      final offline = BacaTepatApi(
        client: MockClient((_) async => throw http.ClientException('offline')),
      );
      await expectLater(
        offline.request('auth/me'),
        throwsA(
          isA<ApiError>().having(
            (e) => e.message,
            'message',
            contains('tidak dapat dihubungi'),
          ),
        ),
      );
    },
  );
  test(
    'upload sends authenticated WAV multipart and actual attempt IDs',
    () async {
      var calls = 0;
      final api = BacaTepatApi(
        client: MockClient((request) async {
          calls++;
          if (request.url.path.endsWith('auth/login')) {
            return http.Response(
              jsonEncode({
                'data': {
                  'token': 'qa-only-token',
                  'user': {'id': 1},
                },
              }),
              200,
            );
          }
          expect(request.headers['authorization'], 'Bearer qa-only-token');
          expect(
            request.headers['content-type'],
            contains('multipart/form-data'),
          );
          final multipart = latin1.decode(request.bodyBytes);
          expect(multipart, contains('name="file"'));
          expect(multipart, contains('filename="rekaman.wav"'));
          expect(multipart, contains('name="soal_id"'));
          expect(multipart, contains('RIFF'));
          return http.Response('{"data":{"rekaman_id":42}}', 201);
        }),
      );
      await api.login('qa', 'QA-only-2026!', 'siswa');
      final response = await api.uploadRecording(pcmWav(Uint8List(32000)), {
        'soal_id': '7',
        'hasil_latihan_id': '9',
      });
      expect(response['data']['rekaman_id'], 42);
      expect(calls, 2);
    },
  );
  test('private recording download expires revoked session', () async {
    var expired = false;
    final api = BacaTepatApi(
      client: MockClient((request) async {
        if (request.url.path.endsWith('auth/login')) {
          return http.Response('{"data":{"token":"qa","user":{"id":1}}}', 200);
        }
        return http.Response('{}', 401);
      }),
    );
    await api.login('qa', 'QA-only-2026!', 'guru');
    api.onExpired = () => expired = true;
    await expectLater(
      api.download('guru/rekaman/1/audio'),
      throwsA(isA<ApiError>()),
    );
    expect(expired, true);
  });
}
