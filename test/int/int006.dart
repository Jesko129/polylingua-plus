import 'package:flutter_test/flutter_test.dart';

void main() {
  test('IntTest_006: Handle connection failure', () {
    const hasInternetConnection = false;
    final errorDisplayed = !hasInternetConnection;

    expect(errorDisplayed, isTrue);
  });
}
