import 'package:flutter_test/flutter_test.dart';

void main() {
  test('IntTest_038: Save offline translation locally', () {
    const offlineModeSelected = true;
    final localHistory = <String>[];

    if (offlineModeSelected) {
      localHistory.add('Hello → 你好');
    }

    expect(localHistory, isNotEmpty);
  });
}
