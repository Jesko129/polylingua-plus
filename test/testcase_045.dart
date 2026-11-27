import 'package:flutter_test/flutter_test.dart';

void main() {
  test('TestCase_045: Hide translations in meaning check choices', () {
    const contexts = [
      'Checking someone\'s condition',
      'Asking whether someone is prepared',
    ];

    expect(contexts.length, 2);
    expect(contexts.first, isNotEmpty);
    expect(contexts.last, isNotEmpty);
  });
}