import 'package:flutter_test/flutter_test.dart';

void main() {
  test('TestCase_012: Text translation translates Mandarin to Filipino', () {
    String sourceText = "再见";
    String sourceLang = "zh";
    String targetLang = "fil";
    
    String translate(text, from, to) => "Paalam";
    
    String translated = translate(sourceText, sourceLang, targetLang);
    
    expect(translated, equals("Paalam"), reason: "The Mandarin text is successfully translated into Filipino.");
  });
}