import 'package:web/web.dart' as web;

Future<String?> readTheme() async =>
    web.window.localStorage.getItem('bacatepat.theme');
Future<void> writeTheme(String value) async =>
    web.window.localStorage.setItem('bacatepat.theme', value);
Future<bool> readReducedMotion() async =>
    web.window.localStorage.getItem('bacatepat.reducedMotion') == 'true';
Future<void> writeReducedMotion(bool value) async =>
    web.window.localStorage.setItem('bacatepat.reducedMotion', '$value');
