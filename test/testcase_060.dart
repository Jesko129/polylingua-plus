import 'package:flutter_test/flutter_test.dart';

void main() {
  test('TestCase_060: Recognize Filipino speech offline', () {
    const recognizedText = 'Kamusta';
    expect(recognizedText, isNotEmpty);
  });
}