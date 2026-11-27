import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:polylingua/services/translation_api.dart';

Matcher errorContaining(String message) {
  return throwsA(
    isA<Exception>().having(
      (e) => e.toString(),
      'message',
      contains(message),
    ),
  );
}

void main() {
  test('TestCase_043: Reject alternatives without primary context (Display Meaning Check dialog for ambiguous text)', () async {
    final api = TranslationApi(
      client: MockClient((_) async {
        return http.Response(
          jsonEncode({
            'translatedText': 'Kumusta',
            'primaryContext': null,
            'alternatives': [
              {
                'translation': 'Handa ka na ba?',
                'context': 'Asking whether someone is prepared',
              },
            ],
          }),
          200,
        );
      }),
    );

    await expectLater(
      api.translateWithMeanings(
        text: 'You good?',
        sourceLanguage: 'English',
        targetLanguage: 'Filipino',
      ),
      errorContaining(
        'The backend did not describe the primary meaning',
      ),
    );
  });
}