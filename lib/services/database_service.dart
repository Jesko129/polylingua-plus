import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'device_service.dart';

class DatabaseService {
  static final SupabaseClient supabase = Supabase.instance.client;

  static Future<int> saveTranslation({
    required String sourceLanguage,
    required String targetLanguage,
    required String sourceText,
    required String translatedText,
  }) async {
    final deviceId = await getOrCreateDeviceId();

    final row = await supabase
        .from('translations')
        .insert({
          'source_language': sourceLanguage,
          'target_language': targetLanguage,
          'source_text': sourceText,
          'translated_text': translatedText,
          'device_id': deviceId,
        })
        .select('id')
        .single();

    final id = row['id'];

    if (id is! int) {
      throw StateError('The saved translation did not have a valid ID.');
    }

    return id;
  }

  static Future<List<Map<String, dynamic>>> getTranslationHistory({
    int limit = 50,
  }) async {
    try {
      final deviceId = await getOrCreateDeviceId();

      final response = await supabase
          .from('translations')
          .select()
          .eq('device_id', deviceId)
          .order('created_at', ascending: false)
          .limit(limit);

      return List<Map<String, dynamic>>.from(response);
    } catch (error) {
      debugPrint('Load history failed: $error');
      return [];
    }
  }

  static Future<void> deleteTranslation(int id) async {
    final deviceId = await getOrCreateDeviceId();

    final deleted = await supabase
        .from('translations')
        .delete()
        .eq('id', id)
        .eq('device_id', deviceId)
        .select('id');

    if (deleted.isEmpty) {
      throw StateError(
        'The translation was not deleted. It may no longer exist, '
        'or your database permissions may not allow deletion.',
      );
    }
  }

  static Future<void> saveOcrRecord({
    required String extractedText,
    String? imagePath,
  }) async {
    try {
      final deviceId = await getOrCreateDeviceId();

      await supabase.from('ocr_records').insert({
        'image_path': imagePath,
        'extracted_text': extractedText,
        'device_id': deviceId,
      });
    } catch (error) {
      debugPrint('Save OCR record failed: $error');
    }
  }

  static Future<void> saveSettings(Map<String, dynamic> values) async {
    try {
      final deviceId = await getOrCreateDeviceId();

      await supabase.from('settings').upsert(
        {
          'device_id': deviceId,
          ...values,
          'updated_at': DateTime.now().toUtc().toIso8601String(),
        },
        onConflict: 'device_id',
      );
    } catch (error) {
      debugPrint('Settings sync failed: $error');
    }
  }

  static Future<Map<String, dynamic>?> getSettings() async {
    try {
      final deviceId = await getOrCreateDeviceId();

      return await supabase
          .from('settings')
          .select()
          .eq('device_id', deviceId)
          .maybeSingle();
    } catch (error) {
      debugPrint('Load settings failed: $error');
      return null;
    }
  }

  static Future<void> saveVoiceSession({
    required String sourceLanguage,
    required String targetLanguage,
    required String transcript,
    required String translatedOutput,
    String? audioPath,
  }) async {
    try {
      final deviceId = await getOrCreateDeviceId();

      await supabase.from('voice_sessions').insert({
        'source_language': sourceLanguage,
        'target_language': targetLanguage,
        'transcript': transcript,
        'translated_output': translatedOutput,
        'audio_path': audioPath,
        'device_id': deviceId,
      });
    } catch (error) {
      debugPrint('Save voice session failed: $error');
    }
  }
}