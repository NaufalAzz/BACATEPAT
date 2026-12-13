String studentStimulus(Object? value, Object? type) {
  final text = value?.toString() ?? '';
  if (type == 'audio_comprehension' && text.trim().isNotEmpty) {
    return 'Dengarkan rekaman, lalu pilih jawaban yang sesuai.';
  }
  if (RegExp(r'^\s*Bunyi yang terdengar\s*:\s*/[\p{L}]+/\s*\.?\s*$', caseSensitive: false, unicode: true).hasMatch(text)) {
    return 'Dengarkan bunyinya, lalu pilih huruf yang sesuai.';
  }
  return text;
}

bool isNeutralAudioInstruction(String text) =>
    text == 'Dengarkan bunyinya, lalu pilih huruf yang sesuai.' ||
    text == 'Dengarkan rekaman, lalu pilih jawaban yang sesuai.';
