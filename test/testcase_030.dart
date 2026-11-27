import 'package:flutter_test/flutter_test.dart';
import 'package:polylingua/services/app_settings.dart';

void main() {
  test('TestCase_030: Set voice preference to Male', () {
    const settings = AppSettings();
    final updated = settings.copyWith(preferredVoice: 'male');
    expect(updated.preferredVoice, 'male');
  });
}