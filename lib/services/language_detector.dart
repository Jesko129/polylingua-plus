class LanguageDetector {
  static const _filipinoWords = {
    'ang', 'ng', 'mga', 'sa', 'ako', 'ikaw', 'siya', 'kami', 'tayo',
    'kayo', 'sila', 'ito', 'iyan', 'iyon', 'hindi', 'oo', 'salamat',
    'kumusta', 'po', 'opo', 'ano', 'saan', 'san', 'sino', 'bakit',
    'paano', 'kailan', 'papunta', 'mahal', 'magandang', 'umaga', 'gabi',
    'hapon', 'tanghali', 'at', 'na', 'ay', 'para', 'may', 'wala', 'pa',
    'lang', 'din', 'rin', 'ka', 'mo', 'ko', 'natin', 'namin', 'nila',
    'ba', 'naman', 'kain', 'tubig', 'pagkain', 'magkano', 'pasensya',
    'paalam', 'sige', 'kasi', 'dito', 'doon', 'ngayon', 'bukas',
  };

  static const _englishWords = {
    'the', 'is', 'are', 'am', 'i', 'you', 'he', 'she', 'we', 'they',
    'a', 'an', 'and', 'of', 'to', 'in', 'on', 'it', 'this', 'that',
    'what', 'where', 'who', 'why', 'how', 'when', 'hello', 'hi', 'thank',
    'thanks', 'please', 'yes', 'no', 'good', 'morning', 'night',
    'evening', 'my', 'your', 'name', 'water', 'food', 'much',
    'sorry', 'goodbye', 'with', 'for', 'have', 'do', 'does', 'can',
  };

  /// Returns 'Mandarin', 'Filipino' or 'English'.
  static String detect(String text) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return 'English';

    final cjk = RegExp(r'[\u4e00-\u9fff]').allMatches(trimmed).length;
    final nonSpace = RegExp(r'\S').allMatches(trimmed).length;
    if (nonSpace > 0 && cjk / nonSpace > 0.3) return 'Mandarin';

    final words = trimmed
        .toLowerCase()
        .split(RegExp(r'[^a-zñ]+'))
        .where((w) => w.isNotEmpty);

    var fil = 0;
    var eng = 0;
    for (final w in words) {
      if (_filipinoWords.contains(w)) fil++;
      if (_englishWords.contains(w)) eng++;
    }

    return fil > eng ? 'Filipino' : 'English';
  }
}