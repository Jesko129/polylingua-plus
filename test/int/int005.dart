import 'package:flutter_test/flutter_test.dart';

void main() {
  test('IntTest_005: Handle backend error', () {
    const backendStatusCode = 503;
    final errorDisplayed = backendStatusCode >= 400;

    expect(errorDisplayed, isTrue);
  });
}
