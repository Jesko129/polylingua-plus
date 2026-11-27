import 'package:flutter_test/flutter_test.dart';
import 'package:polylingua/services/app_settings.dart';

void main() {
  test('TestCase_029: Set theme to Dark', () {
    const settings = AppSettings();
    final updated = settings.copyWith(themeMode: 'dark');
    expect(updated.themeMode, 'dark');
  });
}