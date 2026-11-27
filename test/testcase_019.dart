import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:polylingua/services/translation_api.dart';

void main() {
  test('TestCase_019: Generate speech using female voice', () async {
    final audio = Uint8List.fromList([1, 2, 3, 4]);

    final api = TranslationApi(
      client: MockClient((request) async {
        final body = jsonDecode(request.body);

        expect(body['voiceStyle'], 'female');

        return http.Response.bytes(audio, 200);
      }),
    );

    final result = await api.synthesizeSpeech(
      text: 'Hello',
      language: 'English',
      voiceStyle: 'female',
    );

    expect(result.isNotEmpty, true);
  });
}