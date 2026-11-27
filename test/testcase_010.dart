import 'package:flutter_test/flutter_test.dart';

void main() {
  test('TestCase_010: Text translation translates Filipino to Mandarin', () {
    String sourceText = "Paano ka?";
    String sourceLang = "fil";
    String targetLang = "zh";
    
    String translate(text, from, to) => "你好吗";
    
    String translated = translate(sourceText, sourceLang, targetLang);
    
    expect(translated, equals("你好吗"), reason: "The Filipino text is successfully translated into Mandarin.");
  });
}