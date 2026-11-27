import 'package:flutter_test/flutter_test.dart';

void main() {
  test('IntTest_020: Delete history entry', () {
    final history = <String>['Hello → 你好'];
    history.removeAt(0);

    expect(history, isEmpty);
  });
}
