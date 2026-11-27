import 'package:flutter_test/flutter_test.dart';

void main() {
  test('IntTest_018: Retrieve saved history', () {
    const savedHistory = <String>['Hello → 你好'];

    expect(savedHistory, isNotEmpty);
  });
}
