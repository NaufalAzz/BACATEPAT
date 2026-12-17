import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/audio/device_permissions.dart';
import 'package:mobile/core/components/device_permission_section.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('bacatepat/device_permissions');

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  testWidgets(
    'profile shows actual microphone status and system-picker access',
    (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      var status = 'not_requested';
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
            if (call.method == 'microphoneStatus') return status;
            if (call.method == 'openAppSettings') {
              status = 'granted';
              return null;
            }
            return null;
          });
      await tester.pumpWidget(
        const MaterialApp(home: Scaffold(body: DevicePermissionSection())),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('Belum diizinkan'), findsOneWidget);
      expect(find.textContaining('Tidak diperlukan'), findsOneWidget);
      await tester.tap(find.text('Buka pengaturan aplikasi'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Diizinkan'), findsOneWidget);
      debugDefaultTargetPlatformOverride = null;
    },
  );

  test('unsupported devices do not request Android permissions', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    expect(await DevicePermissions.microphoneStatus(), 'unsupported');
    debugDefaultTargetPlatformOverride = null;
  });
}
