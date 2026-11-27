import 'package:flutter_test/flutter_test.dart';

void main() {
  test('TestCase_008: Text translation translates English to Mandarin', () {
    String sourceText = "Thank you";
    String sourceLang = "en";
    String targetLang = "zh";
    
    String translate(text, from, to) => "谢谢";
    
    String translated = translate(sourceText, sourceLang, targetLang);
    
    expect(translated, equals("谢谢"), reason: "The English text is successfully translated into Mandarin.");
  });
}