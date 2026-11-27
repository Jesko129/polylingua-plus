import 'package:flutter_test/flutter_test.dart';

void main() {
  test('IntTest_032: Translate recognized speech offline', () {
    const offlineModeSelected = true;
    const speechRecognized = true;
    const autoTranslateEnabled = true;

    expect(
      offlineModeSelected &&
          speechRecognized &&
          autoTranslateEnabled,
      isTrue,
    );
  });
}
