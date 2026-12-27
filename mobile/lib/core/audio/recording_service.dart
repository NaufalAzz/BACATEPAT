import 'dart:async';
import 'dart:typed_data';

import 'package:record/record.dart';
import 'package:audioplayers/audioplayers.dart';

import 'audio_focus.dart';
import '../feedback/feedback_manager.dart';
import 'playback_cache_native.dart'
    if (dart.library.js_interop) 'playback_cache_web.dart';

String recordingErrorMessage(Object error) {
  final code = '$error'.toLowerCase();
  if (code.contains('notfound') ||
      code.contains('not_found') ||
      code.contains('no input device')) {
    return 'Mikrofon tidak tersedia. Hubungkan mikrofon, lalu coba lagi.';
  }
  if (code.contains('notallowed') ||
      code.contains('permission denied') ||
      code.contains('ditolak')) {
    return 'Izin mikrofon ditolak. Izinkan mikrofon melalui pengaturan perangkat atau browser.';
  }
  if (error is TimeoutException) {
    return 'Permintaan mikrofon belum dijawab. Izinkan atau tolak di browser, lalu coba lagi.';
  }
  return error is StateError
      ? error.message
      : 'Perekaman gagal. Periksa mikrofon, lalu coba lagi. ($error)';
}

Uint8List pcmWav(Uint8List pcm, {int sampleRate = 16000}) {
  final result = Uint8List(44 + pcm.length);
  final b = ByteData.sublistView(result);
  void text(int at, String value) =>
      result.setRange(at, at + value.length, value.codeUnits);
  text(0, 'RIFF');
  b.setUint32(4, 36 + pcm.length, Endian.little);
  text(8, 'WAVE');
  text(12, 'fmt ');
  b.setUint32(16, 16, Endian.little);
  b.setUint16(20, 1, Endian.little);
  b.setUint16(22, 1, Endian.little);
  b.setUint32(24, sampleRate, Endian.little);
  b.setUint32(28, sampleRate * 2, Endian.little);
  b.setUint16(32, 2, Endian.little);
  b.setUint16(34, 16, Endian.little);
  text(36, 'data');
  b.setUint32(40, pcm.length, Endian.little);
  result.setRange(44, result.length, pcm);
  return result;
}

class RecordingService {
  RecordingService() {
    LearningAudioFocus.register(this, () async {
      final interrupted = _capturing;
      await cancel();
      if (interrupted) onInterrupted?.call();
    });
    playback.onPlayerComplete.listen(
      (_) => LearningAudioFocus.setActive(this, false),
    );
  }
  final recorder = AudioRecorder();
  final playback = AudioPlayer();
  StreamSubscription<Uint8List>? _subscription;
  StreamSubscription<RecordState>? _states;
  final _pcm = BytesBuilder(copy: false);
  bool _capturing = false;
  bool _stopping = false;
  bool _disposed = false;
  int _generation = 0;
  String? _failure;
  String? _tempPath;
  VoidCallback? onInterrupted;
  int get durationMs => (_pcm.length * 1000 ~/ 32000);
  Future<void> start() async {
    final generation = ++_generation;
    await LearningAudioFocus.claim(this);
    await playback.stop();
    _failure = null;
    _stopping = false;
    _pcm.clear();
    if (!await recorder.hasPermission()) {
      throw StateError(
        'Izin mikrofon ditolak. Izinkan mikrofon melalui pengaturan perangkat atau browser.',
      );
    }
    if (_disposed || generation != _generation) {
      await recorder.cancel();
      throw StateError('Perekaman dibatalkan.');
    }
    await MobileFeedback.instance.emit(FeedbackCue.recordStart, awaitEnd: true);
    if (_disposed || generation != _generation) {
      await recorder.cancel();
      throw StateError('Perekaman dibatalkan.');
    }
    final stream = await recorder.startStream(
      const RecordConfig(
        encoder: AudioEncoder.pcm16bits,
        sampleRate: 16000,
        numChannels: 1,
        autoGain: false,
        echoCancel: true,
        noiseSuppress: false,
      ),
    );
    if (_disposed || generation != _generation) {
      await recorder.cancel();
      throw StateError('Perekaman dibatalkan.');
    }
    _capturing = true;
    MobileFeedback.instance.setRecording(true);
    _subscription = stream.listen(
      (bytes) {
        if (_capturing && _pcm.length < 1920000) {
          _pcm.add(bytes.take(1920000 - _pcm.length).toList());
        }
      },
      onError: (Object error) {
        _failure = 'Mikrofon terputus: $error';
        onInterrupted?.call();
      },
    );
    _states = recorder.onStateChanged().listen((state) {
      if (_capturing && !_stopping && state != RecordState.record) {
        _failure = 'Perekaman terinterupsi. Rekam ulang sebelum mengirim.';
        onInterrupted?.call();
      }
    });
  }

  Future<Uint8List> stop() async {
    _stopping = true;
    try {
      await recorder.stop();
    } finally {
      MobileFeedback.instance.setRecording(false);
    }
    _capturing = false;
    await _subscription?.cancel();
    _subscription = null;
    await _states?.cancel();
    _states = null;
    if (_failure != null) {
      _pcm.clear();
      throw StateError(_failure!);
    }
    final pcm = _pcm.takeBytes();
    if (pcm.length < 32000) {
      throw StateError(
        'Rekaman kurang dari satu detik atau kosong. Silakan rekam ulang.',
      );
    }
    // An empty hardware stream can have duration but contains no microphone signal.
    if (!pcm.any((byte) => byte != 0)) {
      throw StateError(
        'Rekaman tidak menangkap suara. Periksa mikrofon dan rekam ulang.',
      );
    }
    final wav = pcmWav(pcm);
    unawaited(MobileFeedback.instance.emit(FeedbackCue.recordStop));
    return wav;
  }

  Future<void> play(Uint8List bytes, {String mimeType = 'audio/wav'}) async {
    final generation = ++_generation;
    await LearningAudioFocus.claim(this);
    await playback.stop();
    if (_disposed ||
        generation != _generation ||
        !LearningAudioFocus.owns(this)) {
      return;
    }
    await deletePlaybackCache(_tempPath);
    _tempPath = null;
    if (generation != _generation) return;
    await playback.play(BytesSource(bytes, mimeType: mimeType));
    LearningAudioFocus.setActive(this, true);
    if (generation != _generation || _disposed) {
      await playback.stop();
    }
    final source = playback.source;
    if (source is DeviceFileSource) _tempPath = source.path;
  }

  Future<void> stopPlayback() {
    LearningAudioFocus.setActive(this, false);
    return playback.stop();
  }

  Future<void> pausePlayback() => playback.pause();

  Future<void> resumePlayback() => playback.resume();
  Future<void> cancel() async {
    _generation++;
    _capturing = false;
    MobileFeedback.instance.setRecording(false);
    LearningAudioFocus.setActive(this, false);
    await _subscription?.cancel();
    _subscription = null;
    await _states?.cancel();
    _states = null;
    _pcm.clear();
    await recorder.cancel();
    await playback.stop();
    await playback.release();
    await deletePlaybackCache(_tempPath);
    _tempPath = null;
  }

  Future<void> dispose() async {
    _disposed = true;
    onInterrupted = null;
    LearningAudioFocus.unregister(this);
    await cancel();
    await recorder.dispose();
    await playback.dispose();
  }
}

typedef VoidCallback = void Function();
