import 'dart:async';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:mobile/features/student/alphabet/audio/local_player_web.dart';

@JS('window.addEventListener')
external void listen(JSString type, JSFunction callback);
@JS('window.parent.postMessage')
external void report(JSAny message, JSString origin);
@JS('window.reviewStop')
external set reviewStop(JSFunction value);
@JS('window.reviewRace')
external set reviewRace(JSFunction value);

void main() {
  final origin = Uri.base.origin;
  final player = WebAlphabetPlayer(baseUri: Uri.parse('$origin/'));
  reviewStop = (() => player.stop().toJS).toJS;
  reviewRace = ((JSString first, JSString second) => (() async {
    await Future.wait([player.play(first.toDart), player.play(second.toDart)]);
  })().toJS).toJS;
  var request = 0;
  void state(String value, [String? error]) => report(
    {'audioReview': true, 'state': value, 'error': error}.jsify()!,
    origin.toJS,
  );
  player.onStart = () => state('playing');
  player.onComplete = () => state('idle');
  player.onError = () => state('error', player.lastFailure.toString());
  listen(
    'message'.toJS,
    ((JSObject event) {
      if (event.getProperty<JSString>('origin'.toJS).toDart != origin) return;
      final data = event.getProperty<JSObject?>('data'.toJS);
      if (data == null ||
          data.getProperty<JSBoolean?>('audioReview'.toJS)?.toDart != true) {
        return;
      }
      final current = ++request;
      final path = data.getProperty<JSString?>('path'.toJS)?.toDart;
      final revision = data.getProperty<JSString?>('revision'.toJS)?.toDart;
      unawaited(() async {
        await player.stop();
        if (current != request) return;
        if (path == null) {
          state('stopped');
          return;
        }
        if (path.contains('..') ||
            !(path.startsWith('assets/audio/alphabet/') ||
                path.startsWith('review/audio-quality/') ||
                path.startsWith('review/alternative-audio/') ||
                path.startsWith('review/sofia-production/') ||
                path.startsWith('review/letter-endings/') ||
                path.startsWith('review/human-audio/') ||
                path.startsWith('review/context-audio/'))) {
          state('error', 'review-path-rejected');
          return;
        }
        state('loading');
        try {
          if (revision != null) player.setAssetRevision(path, revision);
          await player.play(path);
        } catch (error) {
          if (current == request) state('error', error.toString());
        }
      }());
    }).toJS,
  );
  listen('pagehide'.toJS, ((JSObject _) => player.dispose()).toJS);
  state('ready');
}
