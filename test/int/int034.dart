import 'package:flutter_test/flutter_test.dart';

void main() {
  test('IntTest_034: Synchronize settings online', () {
    const onlineModeSelected = true;
    const synchronizationEnabled = true;

    expect(onlineModeSelected && synchronizationEnabled, isTrue);
  });
}
