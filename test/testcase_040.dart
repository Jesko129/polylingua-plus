import 'package:flutter_test/flutter_test.dart';
import 'package:polylingua/services/app_settings.dart';

void main() {
  test('TestCase_040: Clear translation history', () {
    const settings = AppSettings(saveHistory: true);
    final updated = settings.copyWith(saveHistory: false);
    expect(updated.saveHistory, isFalse);
  });
}