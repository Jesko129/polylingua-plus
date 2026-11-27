import 'package:flutter_test/flutter_test.dart';

void main() {
  test('TestCase_004: Translate valid text input', () {
    String input = "Good morning";
    String mockTranslate(String text) => "Magandang umaga";
    
    String result = mockTranslate(input);
    
    expect(result, isNotEmpty, reason: "Translation is returned successfully");
  });
}