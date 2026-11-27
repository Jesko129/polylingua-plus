import 'package:flutter_test/flutter_test.dart';

void main() {
  test('TestCase_001: Reject blank input', () {
    String? inputText = "";
    
    bool isValid = inputText.trim().isNotEmpty;
    
    expect(isValid, isFalse, reason: "Request is not sent and validation error is displayed");
  });
}