import 'package:flutter_test/flutter_test.dart';
import 'package:polylingua/services/app_settings.dart';

void main() {
  test('TestCase_031: Set voice preference to Female', () {
    const settings = AppSettings();
    final updated = settings.copyWith(preferredVoice: 'female');
    expect(updated.preferredVoice, 'female');
  });
}