import 'package:flutter_test/flutter_test.dart';
import 'package:polylingua/services/app_settings.dart';

void main() {
  test('TestCase_036: Set translation mode to Online', () {
    const settings = AppSettings();
    final updated = settings.copyWith(translationMode: 'online');
    expect(updated.translationMode, 'online');
  });
}