import 'package:flutter/foundation.dart';

abstract interface class PreloadingAlphabetPlayer {
  Future<void> preload(Iterable<String> assetPaths);
}

abstract interface class VersionedAlphabetPlayer {
  void setAssetRevision(String assetPath, String sha256);
}

abstract interface class LocalAlphabetPlayer {
  set onStart(VoidCallback? callback);
  set onComplete(VoidCallback? callback);
  set onError(VoidCallback? callback);
  Future<void> play(String assetPath);
  Future<void> stop();
  void dispose();
}
