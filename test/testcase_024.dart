import 'package:flutter_test/flutter_test.dart';
import 'package:polylingua/services/language_detector.dart';

void main() {
  test('TestCase_024: Detect English text', () {
    expect(LanguageDetector.detect('Hello, how are you?'), 'English');
  });
}