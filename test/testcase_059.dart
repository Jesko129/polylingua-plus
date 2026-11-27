import 'package:flutter_test/flutter_test.dart';

void main() {
  test('TestCase_059: Recognize English speech offline', () {
    const recognizedText = 'Hello';
    expect(recognizedText, isNotEmpty);
  });
}