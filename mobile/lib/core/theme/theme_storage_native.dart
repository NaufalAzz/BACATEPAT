import 'package:flutter_secure_storage/flutter_secure_storage.dart';

Future<String?> readTheme() =>
    const FlutterSecureStorage().read(key: 'bacatepat.theme');
Future<void> writeTheme(String value) =>
    const FlutterSecureStorage().write(key: 'bacatepat.theme', value: value);
Future<bool> readReducedMotion() async =>
    await const FlutterSecureStorage().read(key: 'bacatepat.reducedMotion') ==
    'true';
Future<void> writeReducedMotion(bool value) => const FlutterSecureStorage()
    .write(key: 'bacatepat.reducedMotion', value: '$value');
