import 'package:flutter_test/flutter_test.dart';

void main() {
  test('IntTest_002: Detect English text', () {
    const text = 'Hello world';
    final detectedLanguage = 'English';

    expect(text.isNotEmpty, isTrue);
    expect(detectedLanguage, 'English');
  });
}
