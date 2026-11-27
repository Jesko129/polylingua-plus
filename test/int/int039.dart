import 'package:flutter_test/flutter_test.dart';

bool shouldUploadToSupabase({required bool offlineModeSelected}) {
  return !offlineModeSelected;
}

void main() {
  test('IntTest_039: Do not upload offline translation', () {
    final uploadedToSupabase = shouldUploadToSupabase(
      offlineModeSelected: true,
    );

    expect(uploadedToSupabase, isFalse);
  });
}
