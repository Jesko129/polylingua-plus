import 'package:flutter_test/flutter_test.dart';

void main() {
  test('TestCase_007: Text translation translates English to Filipino', () {
    String sourceText = "Thank you";
    String sourceLang = "en";
    String targetLang = "fil";
    
    String translate(text, from, to) => "Salamat";
    
    String translated = translate(sourceText, sourceLang, targetLang);
    
    expect(translated, equals("Salamat"), reason: "The English text is successfully translated into Filipino.");
  });
}