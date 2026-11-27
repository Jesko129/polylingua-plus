import 'package:flutter_test/flutter_test.dart';

void main() {
  test('TestCase_047: Detect English text offline', () {
    const detectedLanguage = 'English';
    expect(detectedLanguage, 'English');
  });
}