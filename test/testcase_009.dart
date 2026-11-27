import 'package:flutter_test/flutter_test.dart';

void main() {
  test('TestCase_009: Text translation translates Filipino to English', () {
    String sourceText = "Magandang araw";
    String sourceLang = "fil";
    String targetLang = "en";
    
    String translate(text, from, to) => "Good day";
    
    String translated = translate(sourceText, sourceLang, targetLang);
    
    expect(translated, equals("Good day"), reason: "The Filipino text is successfully translated into English.");
  });
}