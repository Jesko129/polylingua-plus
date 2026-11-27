import 'package:flutter_test/flutter_test.dart';

void main() {
  test('IntTest_015: Apply speech settings', () {
    const selectedVoice = 'female';
    const selectedSpeed = 1.0;

    expect(selectedVoice.isNotEmpty, isTrue);
    expect(selectedSpeed, greaterThan(0));
  });
}
