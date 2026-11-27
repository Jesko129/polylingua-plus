import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:polylingua/services/translation_api.dart';

void main() {
  test('TestCase_042: Handle translation without alternatives', () async {
    final api = TranslationApi(
      client: MockClient((_) async {
        return http.Response(
          jsonEncode({
            'translatedText': 'Kumusta',
            'primaryContext': null,
            'alternatives': [],
          }),
          200,
        );
      }),
    );

    final result = await api.translateWithMeanings(
      text: 'Hello',
      sourceLanguage: 'English',
      targetLanguage: 'Filipino',
    );

    expect(result.translatedText, 'Kumusta');
    expect(result.alternatives, isEmpty);
  });
}