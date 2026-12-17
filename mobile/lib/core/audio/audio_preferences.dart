import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class AudioPreferences extends ChangeNotifier {
  AudioPreferences({
    Future<String?> Function()? read,
    Future<void> Function(String)? write,
  }) : _read = read ?? (() => const FlutterSecureStorage().read(key: _key)),
       _write =
           write ??
           ((value) =>
               const FlutterSecureStorage().write(key: _key, value: value));
  static const _key = 'bacatepat.audio.v1';
  static final instance = AudioPreferences();
  static const speeds = [0.5, 0.75, 1.0, 1.25, 1.5];
  final Future<String?> Function() _read;
  final Future<void> Function(String) _write;
  Future<void>? _loading;
  Future<void> _saving = Future.value();
  double volume = 1, speed = 1;
  bool muted = false, autoReadQuestions = true;
  String error = '';
  int _revision = 0;
  double get effectiveVolume => muted ? 0 : volume;
  Future<void> load() => _loading ??= _load();
  Future<void> _load() async {
    final revision = _revision;
    try {
      final raw = await _read();
      if (raw == null || revision != _revision) return;
      final value = jsonDecode(raw);
      if (value is! Map) return;
      final v = value['volume'], s = value['speed'];
      if (v is num && v.isFinite) volume = v.toDouble().clamp(0, 1);
      if (s is num && speeds.contains(s)) speed = s.toDouble();
      if (value['muted'] is bool) muted = value['muted'];
      if (value['autoReadQuestions'] is bool) {
        autoReadQuestions = value['autoReadQuestions'];
      }
      notifyListeners();
    } catch (_) {
      /* Defaults remain usable if local storage is unavailable. */
    }
  }

  void update({
    double? volume,
    double? speed,
    bool? muted,
    bool? autoReadQuestions,
  }) {
    if (volume != null && volume.isFinite) this.volume = volume.clamp(0, 1);
    if (speed != null && speeds.contains(speed)) this.speed = speed;
    if (muted != null) this.muted = muted;
    if (autoReadQuestions != null) this.autoReadQuestions = autoReadQuestions;
    final revision = ++_revision;
    final value = jsonEncode({
      'volume': this.volume,
      'speed': this.speed,
      'muted': this.muted,
      'autoReadQuestions': this.autoReadQuestions,
    });
    error = '';
    notifyListeners();
    _saving = _saving.then((_) async {
      try {
        await _write(value);
      } catch (_) {
        if (revision == _revision) {
          error = 'Pengaturan belum tersimpan. Berlaku sementara di sesi ini.';
          notifyListeners();
        }
      }
    });
  }

  void toggleMute() => effectiveVolume == 0
      ? update(muted: false, volume: volume == 0 ? 1 : volume)
      : update(muted: true);
  void reset() =>
      update(volume: 1, speed: 1, muted: false, autoReadQuestions: true);
  Future<void> get saved => _saving;
}
