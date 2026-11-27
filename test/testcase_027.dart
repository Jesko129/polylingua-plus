import 'package:flutter_test/flutter_test.dart';
import 'package:polylingua/services/app_settings.dart';

void main() {
  test('TestCase_027: Set theme to System', () {
    const settings = AppSettings();
    final updated = settings.copyWith(themeMode: 'system');
    expect(updated.themeMode, 'system');
  });
}