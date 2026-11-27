import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:polylingua/services/translation_api.dart';

void main() {
  test('TestCase_014: Generate Mandarin speech from translated text', () async {
    final audio = Uint8List.fromList([1, 2, 3, 4]);

    final api = TranslationApi(
      client: MockClient((request) async {
        final body = jsonDecode(request.body);

        expect(body['text'], '你好');
        expect(body['language'], 'Mandarin');

        return http.Response.bytes(audio, 200);
      }),
    );

    expect(
      await api.synthesizeSpeech(
        text: '你好',
        language: 'Mandarin',
      ),
      orderedEquals(audio),
    );
  });
}