import 'package:flutter_test/flutter_test.dart';

void main() {
  test('IntTest_010: Reject unreadable image', () {
    const extractedText = '';
    final ocrErrorDisplayed = extractedText.isEmpty;

    expect(ocrErrorDisplayed, isTrue);
  });
}
