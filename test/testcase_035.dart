import 'package:flutter_test/flutter_test.dart';
import 'package:polylingua/services/app_settings.dart';

void main() {
  test('TestCase_035: Enable auto-translate after voice input', () {
    const settings = AppSettings();
    final updated = settings.copyWith(autoTranslate: true);
    expect(updated.autoTranslate, isTrue);
  });
}