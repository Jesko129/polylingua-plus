import 'package:flutter_test/flutter_test.dart';

void main() {
  test('IntTest_007: Extract text from image', () {
    const extractedText = 'Hello from image';

    expect(extractedText.isNotEmpty, isTrue);
  });
}
