abstract final class LearningAudioFocus {
  static final _stoppers = <Object, Future<void> Function()>{};
  static final _active = <Object>{};
  static Object? _owner;
  static Future<void> Function()? beforeClaim;
  static bool get decorativeBlocked => _active.isNotEmpty;
  static void setActive(Object owner, bool active) {
    if (active) {
      _active.add(owner);
    } else {
      _active.remove(owner);
    }
  }
  static void register(Object owner, Future<void> Function() stop) =>
      _stoppers[owner] = stop;
  static void unregister(Object owner) {
    _stoppers.remove(owner);
    _active.remove(owner);
    if (_owner == owner) _owner = null;
  }

  static Future<void> claim(Object owner) async {
    await beforeClaim?.call();
    final previous = _owner;
    _owner = owner;
    if (previous != null && previous != owner) {
      await _stoppers[previous]?.call();
    }
  }

  static bool owns(Object owner) => _owner == owner;
}
