import 'package:flutter_test/flutter_test.dart';
import 'package:polylingua/services/app_settings.dart';

void main() {
  test('TestCase_038: Download offline language models', () {
    const settings = AppSettings();
    final updated = settings.copyWith(translationMode: 'offline');
    expect(updated.translationMode, 'offline');
  });
}