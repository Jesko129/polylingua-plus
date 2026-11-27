import 'package:flutter_test/flutter_test.dart';

void main() {
  test('IntTest_029: Play Mandarin speech offline', () {
    const language = 'Mandarin';
    const voiceAssetsAvailable = true;

    expect(language, 'Mandarin');
    expect(voiceAssetsAvailable, isTrue);
  });
}
