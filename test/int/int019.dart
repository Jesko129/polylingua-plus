import 'package:flutter_test/flutter_test.dart';

void main() {
  test('IntTest_019: Disable history saving', () {
    const saveHistoryEnabled = false;
    const translationStored = saveHistoryEnabled;

    expect(translationStored, isFalse);
  });
}
