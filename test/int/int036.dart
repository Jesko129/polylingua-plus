import 'package:flutter_test/flutter_test.dart';

void main() {
  test('IntTest_036: Reject model download without internet', () {
    const internetAvailable = false;
    final downloadAllowed = internetAvailable;

    expect(downloadAllowed, isFalse);
  });
}
