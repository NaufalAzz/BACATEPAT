import 'dart:io';

Future<void> deletePlaybackCache(String? path) async {
  if (path == null) return;
  final file = File(path);
  if (await file.exists()) await file.delete();
}
