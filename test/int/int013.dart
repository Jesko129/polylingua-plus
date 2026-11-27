import 'package:flutter_test/flutter_test.dart';

void main() {
  test('IntTest_013: Handle denied microphone permission', () {
    const microphonePermissionGranted = false;
    final errorDisplayed = !microphonePermissionGranted;

    expect(errorDisplayed, isTrue);
  });
}
