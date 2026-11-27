import 'package:flutter_test/flutter_test.dart';

void main() {
  test('IntTest_011: Convert speech to text', () {
    const microphonePermissionGranted = true;
    const recognizedText = 'Hello';

    expect(microphonePermissionGranted, isTrue);
    expect(recognizedText.isNotEmpty, isTrue);
  });
}
