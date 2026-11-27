import 'package:flutter_test/flutter_test.dart';

void main() {
  test('IntTest_001: Reject blank input', () {
    const inputText = '';
    final isValid = inputText.trim().isNotEmpty;

    expect(isValid, isFalse);
  });
}
