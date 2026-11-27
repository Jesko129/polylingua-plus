import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:image_picker/image_picker.dart';

import 'bundled_tts_service.dart';

class OfflineMediaService {
  final FlutterTts _tts = FlutterTts();
  final BundledTtsService _bundledTts = BundledTtsService();

  String? _activeLanguage;
  String? _activeText;

  void Function()? _onPlaybackComplete;
  StreamSubscription<void>? _bundledCompletionSubscription;

  set onPlaybackComplete(void Function()? callback) {
    _onPlaybackComplete = callback;

    _tts.setCompletionHandler(() {
      if (_activeLanguage == 'English') {
        _activeLanguage = null;
        _activeText = null;
        _onPlaybackComplete?.call();
      }
    });

    _bundledCompletionSubscription ??=
        _bundledTts.onPlaybackComplete.listen((_) {
      if (_activeLanguage == 'Filipino' ||
          _activeLanguage == 'Mandarin') {
        _activeLanguage = null;
        _activeText = null;
        _onPlaybackComplete?.call();
      }
    });
  }

  void _checkAndroid() {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      throw UnsupportedError(
        'Offline OCR and speech are currently available only on Android.',
      );
    }
  }

  Future<String> extractText({
    required XFile image,
    required bool chinese,
  }) async {
    _checkAndroid();

    final recognizer = TextRecognizer(
      script: chinese
          ? TextRecognitionScript.chinese
          : TextRecognitionScript.latin,
    );

    try {
      final result = await recognizer.processImage(
        InputImage.fromFilePath(image.path),
      );
      final text = result.text.trim();

      if (text.isEmpty) {
        throw Exception('No readable text was found in the image');
      }

      return text;
    } finally {
      await recognizer.close();
    }
  }

  Future<void> speak({
    required String text,
    required String language,
    required double speechRate,
  }) async {
    _checkAndroid();

    final cleaned = text.trim();
    if (cleaned.isEmpty) {
      throw Exception('There is no translation to play');
    }

    if (language == 'Filipino' || language == 'Mandarin') {
      await _tts.stop();

      _activeLanguage = language;
      _activeText = cleaned;

      try {
        await _bundledTts.speak(
          text: cleaned,
          language: language,
          speed: speechRate,
        );
      } catch (_) {
        _activeLanguage = null;
        _activeText = null;
        rethrow;
      }

      return;
    }

    if (language != 'English') {
      throw Exception('Unsupported speech language: $language');
    }

    await _bundledTts.stop();

    final voices = await _tts.getVoices;
    if (voices is! List) {
      throw Exception('Could not get the device TTS voices');
    }

    Map<String, String>? selectedVoice;

    for (final voice in voices) {
      if (voice is! Map) continue;

      final name = voice['name'];
      final locale = voice['locale'];
      final networkRequired = voice['network_required']?.toString();
      final features = voice['features']?.toString() ?? '';

      if (name is! String || locale is! String) continue;

      final normalizedLocale = locale.toLowerCase().replaceAll('_', '-');
      final matchesEnglish = normalizedLocale == 'en' ||
          normalizedLocale.startsWith('en-');

      if (matchesEnglish &&
          networkRequired == '0' &&
          !features.toLowerCase().contains('notinstalled')) {
        selectedVoice = {'name': name, 'locale': locale};
        break;
      }
    }

    if (selectedVoice == null) {
      throw Exception(
        'No offline voice is available for English. '
        'Install a voice in your phone’s text-to-speech settings.',
      );
    }

    await _tts.stop();

    final voiceResult = await _tts.setVoice(selectedVoice);
    if (voiceResult != 1) {
      throw Exception('Could not select the offline voice');
    }

    // The app’s 1.0x setting maps to the device engine’s 0.5 rate.
    final rateResult = await _tts.setSpeechRate(
      (speechRate * 0.5).clamp(0.0, 1.0),
    );

    if (rateResult != 1) {
      throw Exception('Could not set the speech rate');
    }

    _activeLanguage = language;
    _activeText = cleaned;

    try {
      final speakResult = await _tts.speak(cleaned);

      if (speakResult != 1) {
        throw Exception('The device could not start speech');
      }
    } catch (_) {
      _activeLanguage = null;
      _activeText = null;
      rethrow;
    }
  }

  Future<void> pause() async {
    if (_activeLanguage == 'English') {
      final result = await _tts.pause();

      if (result != 1) {
        throw StateError('Could not pause the device voice.');
      }
    } else if (_activeLanguage == 'Filipino' ||
        _activeLanguage == 'Mandarin') {
      await _bundledTts.pause();
    } else {
      throw StateError('No offline speech is playing.');
    }
  }

  Future<void> resume() async {
    if (_activeLanguage == 'English') {
      final text = _activeText;

      if (text == null) {
        throw StateError('No paused speech is available.');
      }

      final result = await _tts.speak(text);

      if (result != 1) {
        throw StateError('Could not resume the device voice.');
      }
    } else if (_activeLanguage == 'Filipino' ||
        _activeLanguage == 'Mandarin') {
      await _bundledTts.resume();
    } else {
      throw StateError('No offline speech is paused.');
    }
  }

  Future<void> stop() async {
    _activeLanguage = null;
    _activeText = null;

    await _bundledTts.stop();
    await _tts.stop();
  }

  Future<void> dispose() async {
    _activeLanguage = null;
    _activeText = null;
    _onPlaybackComplete = null;

    await _bundledCompletionSubscription?.cancel();
    await _bundledTts.dispose();
    await _tts.stop();
  }
}