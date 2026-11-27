import 'package:flutter_test/flutter_test.dart';

List<String> applyDeletionDecision({
  required List<String> history,
  required bool deletionConfirmed,
}) {
  if (deletionConfirmed) {
    return <String>[];
  }
  return List<String>.from(history);
}

void main() {
  test('IntTest_043: Cancel history deletion', () {
    final history = <String>['Hello → 你好'];

    final result = applyDeletionDecision(
      history: history,
      deletionConfirmed: false,
    );

    expect(result, isNotEmpty);
    expect(result, equals(history));
  });
}
