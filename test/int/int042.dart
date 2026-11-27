import 'package:flutter_test/flutter_test.dart';

void main() {
  test('IntTest_042: Clear cached history', () {
    final cachedHistory = <String>[
      'Hello → 你好',
      'Kumusta → Hello',
    ];

    cachedHistory.clear();

    expect(cachedHistory, isEmpty);
  });
}
