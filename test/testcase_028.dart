import 'package:flutter_test/flutter_test.dart';
import 'package:polylingua/services/app_settings.dart';

void main() {
  test('TestCase_028: Set theme to Light', () {
    const settings = AppSettings();
    final updated = settings.copyWith(themeMode: 'light');
    expect(updated.themeMode, 'light');
  });
}