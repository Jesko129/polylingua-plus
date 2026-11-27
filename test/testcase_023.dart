import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:image_picker/image_picker.dart';

import 'package:polylingua/services/translation_api.dart';

XFile sampleImage() {
  return XFile.fromData(
    Uint8List.fromList([0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A]),
    name: 'sample.png',
  );
}

void main() {
  test('TestCase_023: Auto-translate extracted text', () async {
    final api = TranslationApi(
      client: MockClient((_) async {
        return http.Response(
          jsonEncode({
            'text': 'Translate Me',
          }),
          200,
          headers: {
            'content-type': 'application/json',
          },
        );
      }),
    );

    final extractedText = await api.extractTextFromImage(sampleImage());

    expect(extractedText, 'Translate Me');
  });
}