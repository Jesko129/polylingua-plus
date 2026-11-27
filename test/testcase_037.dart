import 'package:flutter_test/flutter_test.dart';
import 'package:polylingua/services/app_settings.dart';

void main() {
  test('TestCase_037: Set translation mode to Offline', () {
    const settings = AppSettings();
    final updated = settings.copyWith(translationMode: 'offline');
    expect(updated.translationMode, 'offline');
  });
}