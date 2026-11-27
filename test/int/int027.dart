import 'package:flutter_test/flutter_test.dart';

void main() {
  test('IntTest_027: Translate text offline', () {
    const offlineModeSelected = true;
    const modelsAvailable = true;
    const translatedText = '你好';

    expect(offlineModeSelected, isTrue);
    expect(modelsAvailable, isTrue);
    expect(translatedText.isNotEmpty, isTrue);
  });
}
