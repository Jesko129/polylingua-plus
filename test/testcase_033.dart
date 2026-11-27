import 'package:flutter_test/flutter_test.dart';
import 'package:polylingua/services/app_settings.dart';

void main() {
  test('TestCase_033: Enable autoplay translation', () {
    const settings = AppSettings();
    final updated = settings.copyWith(autoPlayTts: true);
    expect(updated.autoPlayTts, isTrue);
  });
}