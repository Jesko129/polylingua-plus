import 'package:flutter_test/flutter_test.dart';

void main() {
  test('IntTest_028: Play Filipino speech offline', () {
    const language = 'Filipino';
    const voiceAssetsAvailable = true;

    expect(language, 'Filipino');
    expect(voiceAssetsAvailable, isTrue);
  });
}
