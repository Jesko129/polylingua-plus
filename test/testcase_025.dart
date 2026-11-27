import 'package:flutter_test/flutter_test.dart';
import 'package:polylingua/services/language_detector.dart';

void main() {
  test('TestCase_025: Detect Mandarin text', () {
    expect(LanguageDetector.detect('你好，今天天气怎么样？'), 'Mandarin');
  });
}