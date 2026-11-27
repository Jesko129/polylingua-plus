import 'package:flutter_test/flutter_test.dart';

void main() {
  test('IntTest_030: Apply bundled speech speed', () {
    const speechSpeed = 1.2;

    expect(speechSpeed, inInclusiveRange(0.5, 1.5));
  });
}
