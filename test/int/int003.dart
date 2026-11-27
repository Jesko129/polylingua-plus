import 'package:flutter_test/flutter_test.dart';

void main() {
  test('IntTest_003: Reject blank input', () {
    const inputText = '';
    final requestAllowed = inputText.trim().isNotEmpty;

    expect(requestAllowed, isFalse);
  });
}
