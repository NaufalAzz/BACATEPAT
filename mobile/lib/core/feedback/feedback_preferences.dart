import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class FeedbackPreferences extends ChangeNotifier {
  FeedbackPreferences({
    Future<String?> Function()? read,
    Future<void> Function(String)? write,
  }) : _read = read ?? (() => const FlutterSecureStorage().read(key: _key)),
       _write =
           write ??
           ((value) =>
               const FlutterSecureStorage().write(key: _key, value: value));

  static const _key = 'bacatepat.feedback.v1';
  static final instance = FeedbackPreferences();
  final Future<String?> Function() _read;
  final Future<void> Function(String) _write;
  Future<void>? _loading;
  Future<void> _saving = Future.value();
  int _revision = 0;

  bool enabled = true;
  double volume = .4;
  bool interaction = true;
  bool exercise = true;
  bool celebration = true;
  bool notification = true;
  bool haptic = true;

  void previewVolume(double value) {
    if (!value.isFinite) return;
    volume = value.clamp(0, 1);
    notifyListeners();
  }

  Future<void> load() => _loading ??= _load();
  Future<void> _load() async {
    final revision = _revision;
    try {
      final raw = await _read();
      if (raw == null || revision != _revision) return;
      final data = jsonDecode(raw);
      if (data is! Map) return;
      if (data['enabled'] is bool) enabled = data['enabled'];
      if (data['volume'] is num && (data['volume'] as num).isFinite) {
        volume = (data['volume'] as num).toDouble().clamp(0, 1);
      }
      if (data['interaction'] is bool) interaction = data['interaction'];
      if (data['exercise'] is bool) exercise = data['exercise'];
      if (data['celebration'] is bool) celebration = data['celebration'];
      if (data['notification'] is bool) notification = data['notification'];
      if (data['haptic'] is bool) haptic = data['haptic'];
      notifyListeners();
    } catch (_) {
      // Local settings may be unavailable; the defaults remain usable.
    }
  }

  void update({
    bool? enabled,
    double? volume,
    bool? interaction,
    bool? exercise,
    bool? celebration,
    bool? notification,
    bool? haptic,
  }) {
    if (enabled != null) this.enabled = enabled;
    if (volume != null && volume.isFinite) this.volume = volume.clamp(0, 1);
    if (interaction != null) this.interaction = interaction;
    if (exercise != null) this.exercise = exercise;
    if (celebration != null) this.celebration = celebration;
    if (notification != null) this.notification = notification;
    if (haptic != null) this.haptic = haptic;
    final revision = ++_revision;
    final json = jsonEncode({
      'enabled': this.enabled,
      'volume': this.volume,
      'interaction': this.interaction,
      'exercise': this.exercise,
      'celebration': this.celebration,
      'notification': this.notification,
      'haptic': this.haptic,
    });
    notifyListeners();
    _saving = _saving.then((_) async {
      try {
        await _write(json);
      } catch (_) {
        if (revision == _revision) notifyListeners();
      }
    });
  }

  void reset() => update(
    enabled: true,
    volume: .4,
    interaction: true,
    exercise: true,
    celebration: true,
    notification: true,
    haptic: true,
  );
  Future<void> get saved => _saving;
}
