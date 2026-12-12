import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/features/library/youtube_url.dart';

void main() {
  test('Accepts supported YouTube URLs and rejects untrusted references', () {
    for (final url in [
      'https://www.youtube-nocookie.com/embed/aDyvQzT3rhk',
      'https://www.youtube.com/watch?v=aDyvQzT3rhk',
      'https://youtu.be/aDyvQzT3rhk',
    ]) {
      expect(youtubeId(url), 'aDyvQzT3rhk');
    }
    for (final url in ['https://evil.test/aDyvQzT3rhk',
      'http://youtu.be/aDyvQzT3rhk', 'https://youtu.be/',
      'https://user:password@youtu.be/aDyvQzT3rhk']) {
      expect(youtubeId(url), isNull);
    }
  });
}

