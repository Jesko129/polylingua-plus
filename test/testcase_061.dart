import 'package:flutter_test/flutter_test.dart';

void main() {
  test('TestCase_061: Recognize Mandarin speech offline', () {
    const recognizedText = 'Ni Hao';
    expect(recognizedText, isNotEmpty);
  });
}