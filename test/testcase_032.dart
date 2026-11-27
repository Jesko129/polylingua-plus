import 'package:flutter_test/flutter_test.dart';
import 'package:polylingua/services/app_settings.dart';

void main() {
  test('TestCase_032: Update speech speed setting', () {
    const settings = AppSettings();
    final updated = settings.copyWith(speechRate: 1.25);
    expect(updated.speechRate, 1.25);
  });
}