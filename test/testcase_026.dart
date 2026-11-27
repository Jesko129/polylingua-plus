import 'package:flutter_test/flutter_test.dart';
import 'package:polylingua/services/language_detector.dart';

void main() {
  test('TestCase_026: Detect Filipino text', () {
    expect(LanguageDetector.detect('Kumusta ka? Salamat po.'), 'Filipino');
  });
}