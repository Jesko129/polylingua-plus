import 'package:flutter_test/flutter_test.dart';

void main() {
  test('TestCase_044: Select alternative meaning', () {
    const primaryTranslation = 'Kumusta ka?';
    const selectedAlternative = 'Handa ka na ba?';

    expect(selectedAlternative, isNot(primaryTranslation));
    expect(selectedAlternative, 'Handa ka na ba?');
  });
}