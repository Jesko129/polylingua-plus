import 'package:flutter/foundation.dart';
import 'package:google_mlkit_translation/google_mlkit_translation.dart';

class OfflineTranslationService {
  final OnDeviceTranslatorModelManager _modelManager =
      OnDeviceTranslatorModelManager();

  void _checkPlatform() {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      throw UnsupportedError(
        'Offline translation is currently available only on Android.',
      );
    }
  }

  TranslateLanguage _languageFor(String language) {
    switch (language) {
      case 'English':
        return TranslateLanguage.english;
      case 'Mandarin':
        return TranslateLanguage.chinese;
      case 'Filipino':
        return TranslateLanguage.tagalog;
      default:
        throw ArgumentError('Unsupported offline language: $language');
    }
  }

  Future<void> downloadModels() async {
    _checkPlatform();

    for (final language in [
      TranslateLanguage.english,
      TranslateLanguage.chinese,
      TranslateLanguage.tagalog,
    ]) {
      if (await _modelManager.isModelDownloaded(language.bcpCode)) {
        continue;
      }

      final downloaded = await _modelManager.downloadModel(
        language.bcpCode,
        isWifiRequired: true,
      );

      if (!downloaded ||
          !await _modelManager.isModelDownloaded(language.bcpCode)) {
        throw StateError(
          'Could not confirm the ${language.bcpCode} model download.',
        );
      }
    }
  }

  Future<String> translate({
    required String text,
    required String sourceLanguage,
    required String targetLanguage,
  }) async {
    _checkPlatform();

    final cleanedText = text.trim();

    if (cleanedText.isEmpty) {
      throw Exception('Text is required');
    }

    final source = _languageFor(sourceLanguage);
    final target = _languageFor(targetLanguage);

    if (source == target) {
      throw Exception('Source and target languages must be different');
    }

    final translator = OnDeviceTranslator(
      sourceLanguage: source,
      targetLanguage: target,
    );

    late final String result;

    try {
      result = (await translator.translateText(cleanedText)).trim();

      if (result.isEmpty) {
        throw Exception('The offline translator returned no translation');
      }
    } catch (error, stackTrace) {
      debugPrint('Original translation error: $error\n$stackTrace');

      try {
        await translator.close();
      } catch (closeError, closeStackTrace) {
        debugPrint(
          'Translator cleanup error: $closeError\n$closeStackTrace',
        );
      }

      Error.throwWithStackTrace(error, stackTrace);
    }

    await translator.close();
    return result;
  }
}