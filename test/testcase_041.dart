import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:polylingua/services/translation_api.dart';

void main() {
  test('TestCase_041: Parse translation with alternatives', () async {
    final api = TranslationApi(
      client: MockClient((_) async {
        return http.Response(
          jsonEncode({
            'translatedText': 'Kumusta ka?',
            'primaryContext': 'Checking someone\'s condition',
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

    final result = await api.translateWithMeanings(
      text: 'You good?',
      sourceLanguage: 'English',
      targetLanguage: 'Filipino',
    );

    expect(result.translatedText, 'Kumusta ka?');
    expect(result.primaryContext, 'Checking someone\'s condition');
    expect(result.alternatives, hasLength(1));
    expect(result.alternatives.first.translation, 'Handa ka na ba?');
  });
}