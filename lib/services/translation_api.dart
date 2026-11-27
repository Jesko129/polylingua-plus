import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mime/mime.dart';

class TranslationAlternative {
  final String translation;
  final String context;

  const TranslationAlternative({
    required this.translation,
    required this.context,
  });
}

class TranslationResult {
  final String translatedText;
  final String? primaryContext;
  final List<TranslationAlternative> alternatives;

  const TranslationResult({
    required this.translatedText,
    required this.primaryContext,
    required this.alternatives,
  });
}

class TranslationApi {
  //static const String baseUrl = 'http://127.0.0.1:8000';
  static const String baseUrl = 'https://polylingua-backend-upew.onrender.com';

  static const Duration requestTimeout = Duration(seconds: 90);

  final http.Client _client;
  final Duration _timeout;

  TranslationApi({
    http.Client? client,
    this._timeout = requestTimeout,
  })  : _client = client ?? http.Client();

  Future<String> translate({
    required String text,
    required String sourceLanguage,
    required String targetLanguage,
  }) async {
    final result = await translateWithMeanings(
      text: text,
      sourceLanguage: sourceLanguage,
      targetLanguage: targetLanguage,
    );
    return result.translatedText;
  }

  Future<TranslationResult> translateWithMeanings({
    required String text,
    required String sourceLanguage,
    required String targetLanguage,
  }) async {
    final cleanedText = text.trim();

    if (cleanedText.isEmpty) {
      throw Exception('Text is required');
    }

    if (sourceLanguage == targetLanguage) {
      throw Exception('Source and target languages must be different');
    }

    final response = await _postJson(
      endpoint: '/api/translate',
      body: {
        'text': cleanedText,
        'sourceLanguage': sourceLanguage,
        'targetLanguage': targetLanguage,
      },
    );

    final data = _decodeResponse(response);

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(
        data['detail']?.toString() ?? 'Translation request failed',
      );
    }

    final translatedText = data['translatedText']?.toString().trim();

    if (translatedText == null || translatedText.isEmpty) {
      throw Exception('The backend returned no translation');
    }

    final rawPrimaryContext = data['primaryContext'];
    final primaryContext = rawPrimaryContext is String &&
            rawPrimaryContext.trim().isNotEmpty
        ? rawPrimaryContext.trim()
        : null;

    final alternatives = <TranslationAlternative>[];
    final rawAlternatives = data['alternatives'];

    if (rawAlternatives is List) {
      for (final item in rawAlternatives) {
        if (item is! Map) continue;

        final alternativeText =
            item['translation']?.toString().trim() ?? '';
        final context = item['context']?.toString().trim() ?? '';

        if (alternativeText.isEmpty ||
            context.isEmpty ||
            alternativeText.toLowerCase() == translatedText.toLowerCase()) {
          continue;
        }

        alternatives.add(
          TranslationAlternative(
            translation: alternativeText,
            context: context,
          ),
        );

        if (alternatives.length == 2) break;
      }
    }

    if (alternatives.isNotEmpty && primaryContext == null) {
      throw Exception('The backend did not describe the primary meaning');
    }

    return TranslationResult(
      translatedText: translatedText,
      primaryContext: primaryContext,
      alternatives: alternatives,
    );
  }

  Future<Uint8List> synthesizeSpeech({
    required String text,
    required String language,
    String? voiceStyle,
    double speechRate = 1.0,
  }) async {
    final cleanedText = text.trim();

    if (cleanedText.isEmpty) {
      throw Exception('Text is required');
    }

    try {
      final response = await _client
          .post(
            Uri.parse('$baseUrl/api/tts'),
            headers: const {
              'Accept': 'audio/mpeg',
              'Content-Type': 'application/json',
            },
            body: jsonEncode({
              'text': cleanedText,
              'language': language,
              'speechRate': speechRate.clamp(0.5, 1.5),
              'voiceStyle': voiceStyle,
            }),
          )
          .timeout(_timeout);

      if (response.statusCode < 200 || response.statusCode >= 300) {
        var message =
            'Speech request failed (HTTP ${response.statusCode})';

        try {
          final decoded = jsonDecode(utf8.decode(response.bodyBytes));

          if (decoded is Map<String, dynamic> &&
              decoded['detail'] != null) {
            message = decoded['detail'].toString();
          }
        } catch (_) {
          // Keep the HTTP status message if the error body isn't JSON.
        }

        throw Exception(message);
      }

      if (response.bodyBytes.isEmpty) {
        throw Exception('The TTS backend returned empty audio');
      }

      return response.bodyBytes;
    } on TimeoutException {
      throw Exception(
        'Speech request timed out. The server may be waking up, try again.',
      );
    }
  }

  Future<String> extractTextFromImage(XFile image) async {
    final bytes = await image.readAsBytes();

    if (bytes.isEmpty) {
      throw Exception('The selected image is empty');
    }

    final mimeType = lookupMimeType(
      image.name,
      headerBytes: bytes,
    );

    if (mimeType == null || !mimeType.startsWith('image/')) {
      throw Exception(
        'Unsupported image type. '
        'Please choose a JPG, JPEG, PNG, or WebP image.',
      );
    }

    final normalizedMimeType = _normalizeMimeType(mimeType);
    final mimeParts = normalizedMimeType.split('/');

    if (mimeParts.length != 2) {
      throw Exception('Could not determine the image file type');
    }

    final request = http.MultipartRequest(
      'POST',
      Uri.parse('$baseUrl/api/ocr'),
    );

    request.headers['Accept'] = 'application/json';
    request.files.add(
      http.MultipartFile.fromBytes(
        'image',
        bytes,
        filename: _safeFileName(image.name, normalizedMimeType),
        contentType: MediaType(mimeParts[0], mimeParts[1]),
      ),
    );

    try {
      final streamedResponse = await _client
          .send(request)
          .timeout(_timeout);

      final response = await http.Response.fromStream(streamedResponse);
      final data = _decodeResponse(response);

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw Exception(
          data['detail']?.toString() ?? 'OCR request failed',
        );
      }

      final extractedText = data['text']?.toString().trim();

      if (extractedText == null || extractedText.isEmpty) {
        throw Exception('No readable text was found in the image');
      }

      return extractedText;
    } on TimeoutException {
      throw Exception(
        'OCR request timed out. The server may be waking up, try again.',
      );
    } on Exception {
      rethrow;
    } catch (error) {
      throw Exception('Could not connect to the OCR backend: $error');
    }
  }

  Future<http.Response> _postJson({
    required String endpoint,
    required Map<String, dynamic> body,
  }) async {
    final uri = Uri.parse('$baseUrl$endpoint');

    try {
      return await _client
          .post(
            uri,
            headers: const {
              'Accept': 'application/json',
              'Content-Type': 'application/json',
            },
            body: jsonEncode(body),
          )
          .timeout(_timeout);
    } on TimeoutException {
      throw Exception(
        'The request timed out. The server may be waking up, try again.',
      );
    } on FormatException {
      throw Exception('The backend URL is invalid: $baseUrl');
    } on Exception {
      rethrow;
    } catch (error) {
      throw Exception('Could not connect to the backend: $error');
    }
  }

  Map<String, dynamic> _decodeResponse(http.Response response) {
    final responseBody = response.body.trim();

    if (responseBody.isEmpty) {
      throw Exception(
        'The backend returned an empty response '
        '(HTTP ${response.statusCode})',
      );
    }

    try {
      final decoded = jsonDecode(responseBody);

      if (decoded is! Map<String, dynamic>) {
        throw Exception('The backend returned an invalid response format');
      }

      return decoded;
    } on FormatException {
      throw Exception('The backend returned invalid JSON: $responseBody');
    }
  }

  String _normalizeMimeType(String mimeType) {
    switch (mimeType.toLowerCase()) {
      case 'image/jpg':
        return 'image/jpeg';
      default:
        return mimeType.toLowerCase();
    }
  }

  String _safeFileName(String originalName, String mimeType) {
    final trimmedName = originalName.trim();

    if (trimmedName.isNotEmpty && trimmedName.contains('.')) {
      return trimmedName;
    }

    return 'selected_image.${_extensionForMimeType(mimeType)}';
  }

  String _extensionForMimeType(String mimeType) {
    switch (mimeType) {
      case 'image/jpeg':
        return 'jpg';
      case 'image/png':
        return 'png';
      case 'image/webp':
        return 'webp';
      case 'image/gif':
        return 'gif';
      case 'image/bmp':
        return 'bmp';
      default:
        return 'jpg';
    }
  }
}