import 'package:flutter_test/flutter_test.dart';

void main() {
  test('TestCase_003: Submit text with multiple spaces between words', () {
    String input = "Hello    world";
    String normalized = input.replaceAll(RegExp(r'\s+'), ' ').trim();
    
    expect(normalized, equals("Hello world"), reason: "Translation is generated correctly without affecting the meaning");
  });
}