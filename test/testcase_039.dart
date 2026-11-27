import 'package:flutter_test/flutter_test.dart';
import 'package:polylingua/services/app_settings.dart';

void main() {
  test('TestCase_039: Enable save history', () {
    const settings = AppSettings();
    final updated = settings.copyWith(saveHistory: true);
    expect(updated.saveHistory, isTrue);
  });
}