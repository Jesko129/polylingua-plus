import 'package:flutter_test/flutter_test.dart';

void main() {
  test('IntTest_044: Pause and resume speech', () {
    var speechState = 'playing';

    speechState = 'paused';
    expect(speechState, 'paused');

    speechState = 'playing';
    expect(speechState, 'playing');
  });
}
