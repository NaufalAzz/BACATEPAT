import 'package:flutter/foundation.dart';

import 'theme_storage.dart';

class ThemePreferences extends ChangeNotifier {
  ThemePreferences({
    Future<String?> Function()? read,
    Future<void> Function(String)? write,
  }) : _read = read ?? readTheme,
       _write = write ?? writeTheme;
  static final instance = ThemePreferences();
  final Future<String?> Function() _read;
  final Future<void> Function(String) _write;
  Future<void> _saving = Future.value();
  DateTime? _lastToggle;
  bool get cinematicTransition {
    final elapsed = _lastToggle == null
        ? null
        : DateTime.now().difference(_lastToggle!);
    return elapsed != null &&
        !elapsed.isNegative &&
        elapsed < const Duration(milliseconds: 1200);
  }
  bool dark = false;
  bool teacher = false;
  Future<void> load() async {
    _lastToggle = null;
    try {
      dark = await _read() == 'dark';
    } catch (_) {
      dark = false;
    }
  }

  void toggle() {
    dark = !dark;
    _lastToggle = DateTime.now();
    final value = dark ? 'dark' : 'light';
    notifyListeners();
    _saving = _saving.then((_) async {
      try {
        await _write(value);
      } catch (_) {
        /* Theme remains usable when device storage is unavailable. */
      }
    });
  }

  void setTeacher(bool value) {
    if (teacher == value) return;
    teacher = value;
    notifyListeners();
  }

  Future<void> get saved => _saving;

}
