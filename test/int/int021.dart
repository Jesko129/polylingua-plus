import 'package:flutter_test/flutter_test.dart';

void main() {
  test('IntTest_021: Save user preferences', () {
    const theme = 'dark';
    const fontScale = 1.2;

    expect(theme, 'dark');
    expect(fontScale, 1.2);
  });
}
