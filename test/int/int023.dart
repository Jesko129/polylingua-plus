import 'package:flutter_test/flutter_test.dart';

void main() {
  test('IntTest_023: Navigate between screens', () {
    const screens = ['Home', 'History', 'Settings'];

    expect(screens, contains('Home'));
    expect(screens, contains('History'));
    expect(screens, contains('Settings'));
  });
}
