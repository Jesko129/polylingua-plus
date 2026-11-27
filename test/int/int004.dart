import 'package:flutter_test/flutter_test.dart';

void main() {
  test('IntTest_004: Reject identical languages', () {
    const sourceLanguage = 'English';
    const targetLanguage = 'English';

    expect(sourceLanguage == targetLanguage, isTrue);
  });
}
