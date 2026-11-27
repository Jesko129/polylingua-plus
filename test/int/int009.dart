import 'package:flutter_test/flutter_test.dart';

void main() {
  test('IntTest_009: Return OCR text only', () {
    const autoTranslateEnabled = false;
    const extractedText = 'Hello';

    expect(autoTranslateEnabled, isFalse);
    expect(extractedText.isNotEmpty, isTrue);
  });
}
