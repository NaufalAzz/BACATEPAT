import 'dart:convert';

import 'package:flutter/services.dart';

import '../alphabet_data.dart';

abstract interface class AlphabetAudioCatalog {
  Future<String?> reviewedPathFor(AlphabetLetter letter);
}

class AlphabetRecording {
  const AlphabetRecording(this.path, {required this.teacher, this.revision});
  final String path;
  final bool teacher;
  final String? revision;
}

abstract interface class TieredAlphabetAudioCatalog
    implements AlphabetAudioCatalog {
  Future<List<AlphabetRecording>> recordingsFor(
    AlphabetLetter letter, {
    bool example = false,
  });
}

class BundledAlphabetAudioCatalog implements TieredAlphabetAudioCatalog {
  BundledAlphabetAudioCatalog({AssetBundle? bundle})
    : _bundle = bundle ?? rootBundle;
  final AssetBundle _bundle;
  Future<Map<String, dynamic>>? _catalog;

  Future<Map<String, dynamic>> _loadCatalog() => _catalog ??= _bundle
      .loadString('assets/audio/alphabet/catalog.json')
      .then((text) => jsonDecode(text) as Map<String, dynamic>);

  @override
  Future<List<AlphabetRecording>> recordingsFor(
    AlphabetLetter letter, {
    bool example = false,
  }) async {
    final recordings = <AlphabetRecording>[];
    try {
      final catalog = await _loadCatalog();
      final key = '${letter.id}${example ? '-word' : ''}';
      final text = example ? letter.exampleWord : letter.pronunciation;
      final teacher = (catalog['teacher'] as Map?)?[key];
      if (teacher is Map &&
          teacher['reviewed'] == true &&
          teacher['locale'] == 'id-ID' &&
          teacher['text'] == text &&
          teacher['license'] is String &&
          (teacher['license'] as String).isNotEmpty &&
          teacher['path'] == 'assets/audio/alphabet/teacher/$key.mp3') {
        try {
          if ((await _bundle.load(teacher['path'] as String)).lengthInBytes >
              0) {
            recordings.add(
              AlphabetRecording(teacher['path'] as String, teacher: true),
            );
          }
        } catch (_) {
          /* Continue with bundled speech when a teacher file is missing. */
        }
      }
      final bundled = (catalog['clips'] as Map?)?[key];
      final neuralPath =
          'assets/audio/alphabet/${example ? 'words' : 'letters'}/${letter.id}.mp3';
      final consistentProfile =
          bundled is Map &&
          bundled['path'] == neuralPath &&
          bundled['voice'] == 'sofia' &&
          bundled['provider'] == 'Libra-TTS' &&
          bundled['model'] == 'Ekam/Libra-TTS' &&
          bundled['modelLanguage'] == 'id' &&
          bundled['gender'] == 'Female' &&
          bundled['locale'] == 'id-ID' &&
          bundled['rate'] == '+0%' &&
          bundled['sha256'] is String &&
          RegExp(r'^[a-f0-9]{64}$').hasMatch(bundled['sha256'] as String) &&
          bundled['pitch'] == 'default';
      if (catalog['locale'] == 'id-ID' &&
          bundled is Map &&
          bundled['text'] == text &&
          consistentProfile) {
        try {
          final bytes = await _bundle.load(bundled['path'] as String);
          final data = bytes.buffer.asUint8List(
            bytes.offsetInBytes,
            bytes.lengthInBytes,
          );
          final isMp3 =
              data.length > 128 &&
              ((data[0] == 0x49 && data[1] == 0x44 && data[2] == 0x33) ||
                  (data[0] == 0xff && data[1] & 0xe0 == 0xe0));
          if (isMp3) {
            recordings.add(
              AlphabetRecording(
                bundled['path'] as String,
                teacher: false,
                revision: bundled['sha256'] as String,
              ),
            );
          }
        } catch (_) {
          /* A missing bundled clip is reported by the controller. */
        }
      }
    } catch (_) {
      /* The controller reports an empty source list as an audio error. */
    }
    return recordings;
  }

  @override
  Future<String?> reviewedPathFor(AlphabetLetter letter) async {
    try {
      final catalog = await _loadCatalog();
      if (catalog['locale'] != 'id-ID' ||
          (catalog['voice'] as String? ?? '').trim().isEmpty ||
          (catalog['license'] as String? ?? '').trim().isEmpty ||
          !(catalog['reviewedLetters'] as List).contains(letter.id) ||
          catalog['pronunciations'][letter.id] != letter.pronunciation ||
          letter.audioPath == null) {
        return null;
      }
      final bytes = await _bundle.load(letter.audioPath!);
      return bytes.lengthInBytes > 0 ? letter.audioPath : null;
    } catch (_) {
      return null;
    }
  }
}
