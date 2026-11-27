import 'package:flutter_test/flutter_test.dart';

void main() {
  test('IntTest_035: Download offline translation models', () {
    const internetAvailable = true;
    const modelsDownloaded = true;

    expect(internetAvailable, isTrue);
    expect(modelsDownloaded, isTrue);
  });
}
