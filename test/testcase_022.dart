import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:image_picker/image_picker.dart';

import 'package:polylingua/services/translation_api.dart';

Matcher errorContaining(String message) {
  return throwsA(
    isA<Exception>().having(
      (error) => error.toString(),
      'message',
      contains(message),
    ),
  );
}

XFile sampleImage() {
  return XFile.fromData(
    Uint8List.fromList([0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A]),
    name: 'sample.png',
  );
}

void main() {
  test('TestCase_022: No text detected in image', () async {
    final api = TranslationApi(
      client: MockClient((_) async {
        return http.Response(
          jsonEncode({
            'text': ' ',
          }),
          200,
          headers: {
            'content-type': 'application/json',
          },
        );
      }),
    );

    await expectLater(
      api.extractTextFromImage(sampleImage()),
      errorContaining('No readable text was found'),
    );
  });
}