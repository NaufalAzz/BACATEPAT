class PlaybackFailure implements Exception {
  const PlaybackFailure(this.source, this.code, [this.detail]);
  final String source;
  final String code;
  final String? detail;

  @override
  String toString() => '$source: $code${detail == null ? '' : ' ($detail)'}';
}

abstract interface class PlaybackDiagnostics {
  PlaybackFailure? get lastFailure;
}

String playbackErrorCode(Object error) =>
    error is PlaybackFailure ? error.code : error.toString();
