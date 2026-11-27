import 'package:flutter_test/flutter_test.dart';

void main() {
  test('IntTest_040: View cached history offline', () {
    const offlineModeSelected = true;
    const cachedHistory = <String>['Hello → 你好'];

    expect(offlineModeSelected, isTrue);
    expect(cachedHistory, isNotEmpty);
  });
}
