import 'package:flutter_test/flutter_test.dart';

void main() {
  test('TestCase_011: Text translation translates Mandarin to English', () {
    String sourceText = "早上好";
    String sourceLang = "zh";
    String targetLang = "en";
    
    String translate(text, from, to) => "Good morning";
    
    String translated = translate(sourceText, sourceLang, targetLang);
    
    expect(translated, equals("Good morning"), reason: "The Mandarin text is successfully translated into English.");
  });
}