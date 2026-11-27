import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppSettings {
  final String sourceLanguage;
  final String targetLanguage;
  final String themeMode;
  final String preferredVoice;
  final String translationMode;
  final bool autoPlayTts;
  final bool saveHistory;
  final bool autoTranslate;
  final double speechRate;
  final double fontScale;

  const AppSettings({
    this.sourceLanguage = 'Auto-detect',
    this.targetLanguage = 'Mandarin',
    this.themeMode = 'system',
    this.preferredVoice = 'female',
    this.translationMode = 'online',
    this.autoPlayTts = false,
    this.saveHistory = true,
    this.autoTranslate = true,
    this.speechRate = 1.0,
    this.fontScale = 1.0,
  });

  factory AppSettings.fromMap(Map<String, dynamic> map) => AppSettings(
        sourceLanguage: map['sourceLanguage'] as String? ?? 'Auto-detect',
        targetLanguage: map['targetLanguage'] as String? ?? 'Mandarin',
        themeMode: map['themeMode'] as String? ?? 'system',
        preferredVoice: map['preferredVoice'] as String? ?? 'female',
        translationMode: map['translationMode'] as String? ?? 'online',
        autoPlayTts: map['autoPlayTts'] as bool? ?? false,
        saveHistory: map['saveHistory'] as bool? ?? true,
        autoTranslate: map['autoTranslate'] as bool? ?? true,
        speechRate: (map['speechRate'] as num?)?.toDouble() ?? 1.0,
        fontScale: (map['fontScale'] as num?)?.toDouble() ?? 1.0,
      );

  Map<String, dynamic> toMap() => {
        'sourceLanguage': sourceLanguage,
        'targetLanguage': targetLanguage,
        'themeMode': themeMode,
        'preferredVoice': preferredVoice,
        'translationMode': translationMode,
        'autoPlayTts': autoPlayTts,
        'saveHistory': saveHistory,
        'autoTranslate': autoTranslate,
        'speechRate': speechRate,
        'fontScale': fontScale,
      };

  AppSettings copyWith({
    String? sourceLanguage,
    String? targetLanguage,
    String? themeMode,
    String? preferredVoice,
    String? translationMode,
    bool? autoPlayTts,
    bool? saveHistory,
    bool? autoTranslate,
    double? speechRate,
    double? fontScale,
  }) =>
      AppSettings(
        sourceLanguage: sourceLanguage ?? this.sourceLanguage,
        targetLanguage: targetLanguage ?? this.targetLanguage,
        themeMode: themeMode ?? this.themeMode,
        preferredVoice: preferredVoice ?? this.preferredVoice,
        translationMode: translationMode ?? this.translationMode,
        autoPlayTts: autoPlayTts ?? this.autoPlayTts,
        saveHistory: saveHistory ?? this.saveHistory,
        autoTranslate: autoTranslate ?? this.autoTranslate,
        speechRate: speechRate ?? this.speechRate,
        fontScale: fontScale ?? this.fontScale,
      );

  ThemeMode get flutterThemeMode => switch (themeMode) {
        'light' => ThemeMode.light,
        'dark' => ThemeMode.dark,
        _ => ThemeMode.system,
      };
}

class AppSettingsStore {
  static const _storageKey = 'polylingua_settings';

  static Future<AppSettings> load() async {
    final prefs = await SharedPreferences.getInstance();
    final json = prefs.getString(_storageKey);
    if (json == null) return const AppSettings();

    try {
      return AppSettings.fromMap(
        jsonDecode(json) as Map<String, dynamic>,
      );
    } on FormatException {
      return const AppSettings();
    } on TypeError {
      return const AppSettings();
    }
  }

  static Future<void> save(AppSettings settings) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_storageKey, jsonEncode(settings.toMap()));
  }
}