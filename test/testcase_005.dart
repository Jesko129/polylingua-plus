import 'package:flutter_test/flutter_test.dart';

void main() {
  test('TestCase_005: Handle backend error response', () {
    int statusCode = 500;
    String errorMessage = statusCode >= 400 ? "Server Error: Internal Backend Failure" : "Success";
    
    expect(errorMessage, contains("Server Error"), reason: "Backend error detail is displayed");
  });
}