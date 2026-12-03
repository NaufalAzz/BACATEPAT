abstract final class LearningAudioFocus {
  static final _stoppers = <Object, Future<void> Function()>{};
  static Object? _owner;
  static void register(Object owner, Future<void> Function() stop) =>
      _stoppers[owner] = stop;
  static void unregister(Object owner) {
    _stoppers.remove(owner);
    if (_owner == owner) _owner = null;
  }

  static Future<void> claim(Object owner) async {
    final previous = _owner;
    _owner = owner;
    if (previous != null && previous != owner) {
      await _stoppers[previous]?.call();
    }
  }

  static bool owns(Object owner) => _owner == owner;
}
