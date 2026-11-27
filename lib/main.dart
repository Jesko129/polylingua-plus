import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lpinyin/lpinyin.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:supabase_flutter/supabase_flutter.dart';

import 'services/app_settings.dart';
import 'services/database_service.dart';
import 'services/history_store.dart';
import 'services/language_detector.dart';
import 'services/offline_media_service.dart';
import 'services/offline_translation_service.dart';
import 'services/translation_api.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await Supabase.initialize(
      url: 'https://mtgwjcoplynfhaitmczc.supabase.co',
      anonKey: 'sb_publishable_TepuQ8w_RvtC92tFz8qieQ_KTUbD0EO',
    );
  } catch (error) {
    debugPrint('Supabase initialization: $error');
  }

  runApp(const PolylinguaApp());
}

class PolylinguaApp extends StatefulWidget {
  const PolylinguaApp({super.key});

  @override
  State<PolylinguaApp> createState() => _PolylinguaAppState();
}

class _PolylinguaAppState extends State<PolylinguaApp> {
  AppSettings settings = const AppSettings();

  bool settingsLoaded = false;
  bool introDone = false;

  Timer? _syncTimer;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  @override
  void dispose() {
    _syncTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadSettings() async {
    try {
      final loaded = await AppSettingsStore.load();

      if (!mounted) return;

      setState(() {
        settings = loaded;
        settingsLoaded = true;
      });

      _scheduleSync(loaded);
    } catch (error) {
      debugPrint('Could not load settings: $error');

      if (mounted) {
        setState(() => settingsLoaded = true);
      }
    }
  }

  void _scheduleSync(AppSettings next) {
    _syncTimer?.cancel();

    if (next.translationMode != 'online') return;

    _syncTimer = Timer(
      const Duration(milliseconds: 700),
      () {
        if (!mounted || settings.translationMode != 'online') {
          return;
        }

        DatabaseService.saveSettings({
          'theme': next.themeMode,
          'default_source_language': next.sourceLanguage,
          'default_target_language': next.targetLanguage,
          'preferred_voice': next.preferredVoice,
          'speech_rate': next.speechRate,
          'font_scale': next.fontScale,
          'auto_play_tts': next.autoPlayTts,
          'auto_translate': next.autoTranslate,
          'save_history': next.saveHistory,
        });
      },
    );
  }

  Future<void> _updateSettings(AppSettings next) async {
    setState(() => settings = next);

    await AppSettingsStore.save(next);

    if (mounted && identical(settings, next)) {
      _scheduleSync(next);
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Polylingua+',
      themeMode: settings.flutterThemeMode,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          textScaler: TextScaler.linear(settings.fontScale),
        ),
        child: child ?? const SizedBox.shrink(),
      ),
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xfff6f7f8),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xff247cf0),
          brightness: Brightness.light,
        ),
        fontFamily: 'Arial',
      ),
      darkTheme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xff20242b),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xff5c9bff),
          brightness: Brightness.dark,
        ),
        fontFamily: 'Arial',
      ),
      home: !settingsLoaded
          ? const Scaffold(
              body: Center(
                child: CircularProgressIndicator(),
              ),
            )
          : introDone
              ? PolylinguaHome(
                  settings: settings,
                  onSettingsChanged: _updateSettings,
                )
              : AnimatedIntroScreen(
                  onFinished: () {
                    setState(() => introDone = true);
                  },
                ),
    );
  }
}

class AnimatedIntroScreen extends StatefulWidget {
  final VoidCallback onFinished;

  const AnimatedIntroScreen({
    super.key,
    required this.onFinished,
  });

  @override
  State<AnimatedIntroScreen> createState() => _AnimatedIntroScreenState();
}

class _AnimatedIntroScreenState extends State<AnimatedIntroScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _fade;
  late final Animation<double> _scale;

  Timer? _timer;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1300),
    );

    _fade = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeIn,
    );

    _scale = Tween<double>(
      begin: 0.92,
      end: 1,
    ).animate(
      CurvedAnimation(
        parent: _controller,
        curve: Curves.easeOutBack,
      ),
    );

    _controller.forward();

    _timer = Timer(const Duration(seconds: 3), () {
      if (mounted) {
        widget.onFinished();
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        color: const Color(0xff0e1830),
        child: Center(
          child: FadeTransition(
            opacity: _fade,
            child: ScaleTransition(
              scale: _scale,
              child: Image.asset(
                'assets/images/intro.png',
                fit: BoxFit.contain,
                width: MediaQuery.of(context).size.width * 0.86,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

enum SpeechPlaybackState {
  idle,
  starting,
  playing,
  paused,
}

class PolylinguaHome extends StatefulWidget {
  final AppSettings settings;
  final Future<void> Function(AppSettings) onSettingsChanged;

  const PolylinguaHome({
    super.key,
    required this.settings,
    required this.onSettingsChanged,
  });

  @override
  State<PolylinguaHome> createState() => _PolylinguaHomeState();
}

class _PolylinguaHomeState extends State<PolylinguaHome> {
  static const String autoDetect = 'Auto-detect';

  final TranslationApi translationApi = TranslationApi();

  final OfflineTranslationService offlineTranslation =
      OfflineTranslationService();

  final OfflineMediaService offlineMedia = OfflineMediaService();

  final TextEditingController textController = TextEditingController();
  final AudioPlayer audioPlayer = AudioPlayer();
  final ImagePicker imagePicker = ImagePicker();
  final stt.SpeechToText speechToText = stt.SpeechToText();

  final List<String> supportedLanguages = const [
    'English',
    'Mandarin',
    'Filipino',
  ];

  final List<String> sourceOptions = const [
    autoDetect,
    'English',
    'Mandarin',
    'Filipino',
  ];

  final List<TranslationItem> history = [];

  int selectedIndex = 0;

  String sourceLanguage = autoDetect;
  String targetLanguage = 'Mandarin';
  String translatedText = '';
  String? detectedLanguage;

  bool isTranslating = false;
  bool isListening = false;
  bool isReadingImage = false;
  bool wasVoiceInput = false;
  bool isDownloadingOfflineModels = false;
  bool isLoadingHistory = true;
  bool isChangingHistory = false;

  Timer? _historySyncTimer;
  bool _historySyncing = false;
  bool _historySyncErrorShown = false;
  int _historyLoadVersion = 0;

  SpeechPlaybackState speechState = SpeechPlaybackState.idle;

  bool speechControlBusy = false;
  bool speechUsesOffline = false;

  StreamSubscription<void>? _onlinePlaybackSubscription;

  @override
  void initState() {
    super.initState();

    sourceLanguage = widget.settings.sourceLanguage;
    targetLanguage = widget.settings.targetLanguage;

    _onlinePlaybackSubscription =
        audioPlayer.onPlayerComplete.listen((_) {
      _speechFinished();
    });

    offlineMedia.onPlaybackComplete = _speechFinished;

    _loadTranslationHistory();

    _historySyncTimer = Timer.periodic(
      const Duration(seconds: 30),
      (_) => _syncHistory(),
    );
  }

  @override
  void didUpdateWidget(covariant PolylinguaHome oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.settings.sourceLanguage !=
        widget.settings.sourceLanguage) {
      sourceLanguage = widget.settings.sourceLanguage;
    }

    if (oldWidget.settings.targetLanguage !=
        widget.settings.targetLanguage) {
      targetLanguage = widget.settings.targetLanguage;
    }

    if (oldWidget.settings.translationMode !=
            widget.settings.translationMode &&
        widget.settings.translationMode == 'online') {
      _syncHistory();
    }
  }

  @override
  void dispose() {
    _historySyncTimer?.cancel();
    _onlinePlaybackSubscription?.cancel();

    textController.dispose();
    audioPlayer.dispose();
    speechToText.stop();
    offlineMedia.dispose();

    super.dispose();
  }

  bool _hasChinese(String text) {
    return RegExp(r'[\u4E00-\u9FFF]').hasMatch(text);
  }

  String _toPinyin(String text) {
    final cleaned = text.trim();

    if (cleaned.isEmpty) return '';

    return PinyinHelper.getPinyinE(
      cleaned,
      separator: ' ',
      format: PinyinFormat.WITH_TONE_MARK,
    );
  }

  String _normalizeForSpeech(String text) {
    return text
        .replaceAll('|', ' ')
        .replaceAll('_', ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  Future<void> _playSpeech(String text, String language) async {
    final cleaned = _normalizeForSpeech(text);

    if (cleaned.isEmpty) {
      _showMessage('There is no translation to play');
      return;
    }

    if (speechState != SpeechPlaybackState.idle || speechControlBusy) {
      _showMessage('Stop the current speech before playing another.');
      return;
    }

    final useOffline = widget.settings.translationMode == 'offline';

    setState(() {
      speechUsesOffline = useOffline;
      speechState = SpeechPlaybackState.starting;
    });

    try {
      await audioPlayer.stop();
      await offlineMedia.stop();

      if (useOffline) {
        _showMessage(
          'Using an offline voice; the male/female preference may not apply.',
        );

        await offlineMedia.speak(
          text: cleaned,
          language: language,
          speechRate: widget.settings.speechRate,
        );
      } else {
        final audioBytes = await translationApi.synthesizeSpeech(
          text: cleaned,
          language: language,
          voiceStyle: widget.settings.preferredVoice.toLowerCase(),
          speechRate: widget.settings.speechRate,
        );

        if (!mounted) return;

        await audioPlayer.play(
          BytesSource(audioBytes, mimeType: 'audio/mpeg'),
        );
      }

      if (!mounted) return;

      if (speechState == SpeechPlaybackState.starting) {
        setState(() {
          speechState = SpeechPlaybackState.playing;
        });
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          speechState = SpeechPlaybackState.idle;
        });

        _showMessage('Could not play speech: $error');
      }
    }
  }

  void _speechFinished() {
    if (!mounted) return;

    setState(() {
      speechState = SpeechPlaybackState.idle;
    });
  }

  Future<void> _toggleSpeechPause() async {
    if (speechControlBusy ||
        (speechState != SpeechPlaybackState.playing &&
            speechState != SpeechPlaybackState.paused)) {
      return;
    }

    final wasPlaying = speechState == SpeechPlaybackState.playing;

    setState(() => speechControlBusy = true);

    try {
      if (wasPlaying) {
        if (speechUsesOffline) {
          await offlineMedia.pause();
        } else {
          await audioPlayer.pause();
        }
      } else {
        if (speechUsesOffline) {
          await offlineMedia.resume();
        } else {
          await audioPlayer.resume();
        }
      }

      if (!mounted) return;

      if (speechState != SpeechPlaybackState.idle) {
        setState(() {
          speechState = wasPlaying
              ? SpeechPlaybackState.paused
              : SpeechPlaybackState.playing;
        });
      }
    } catch (error) {
      if (mounted) {
        _showMessage('Could not control speech: $error');
      }
    } finally {
      if (mounted) {
        setState(() => speechControlBusy = false);
      }
    }
  }

  Future<void> _stopSpeech() async {
    if (speechControlBusy ||
        speechState == SpeechPlaybackState.idle ||
        speechState == SpeechPlaybackState.starting) {
      return;
    }

    setState(() => speechControlBusy = true);

    try {
      if (speechUsesOffline) {
        await offlineMedia.stop();
      } else {
        await audioPlayer.stop();
      }

      if (mounted) {
        setState(() {
          speechState = SpeechPlaybackState.idle;
        });
      }
    } catch (error) {
      if (mounted) {
        _showMessage('Could not stop speech: $error');
      }
    } finally {
      if (mounted) {
        setState(() => speechControlBusy = false);
      }
    }
  }

  Widget _buildSpeechControls() {
    if (speechState == SpeechPlaybackState.idle) {
      return const SizedBox.shrink();
    }

    final starting = speechState == SpeechPlaybackState.starting;
    final paused = speechState == SpeechPlaybackState.paused;

    return Material(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      child: SafeArea(
        top: false,
        bottom: false,
        child: Row(
          children: [
            const SizedBox(width: 16),
            Expanded(
              child: Text(
                starting
                    ? 'Preparing speech...'
                    : paused
                        ? 'Speech paused'
                        : 'Playing speech',
              ),
            ),
            IconButton(
              tooltip: paused ? 'Resume speech' : 'Pause speech',
              icon: Icon(
                paused ? Icons.play_arrow : Icons.pause,
              ),
              onPressed:
                  starting || speechControlBusy ? null : _toggleSpeechPause,
            ),
            IconButton(
              tooltip: 'Stop speech',
              icon: const Icon(Icons.stop),
              onPressed: starting || speechControlBusy ? null : _stopSpeech,
            ),
          ],
        ),
      ),
    );
  }

  Future<void> speakTranslation(String text) {
    return _playSpeech(text, targetLanguage);
  }

  Future<void> _speakHistoryTranslation(TranslationItem item) {
    final language = item.languages.split(' → ').last;
    return _playSpeech(item.translation, language);
  }

  Future<void> _refreshLocalHistory() async {
    final version = ++_historyLoadVersion;
    final rows = await HistoryStore.load();

    if (!mounted || version != _historyLoadVersion) return;

    setState(() {
      history
        ..clear()
        ..addAll(
          rows.map(
            (row) => TranslationItem(
              localKey: row['key'] as String,
              id: row['remoteId'] as int?,
              source: row['source'] as String,
              translation: row['translation'] as String,
              languages: row['languages'] as String,
            ),
          ),
        );
    });
  }

  Future<void> _loadTranslationHistory() async {
    try {
      await _refreshLocalHistory();
    } catch (error) {
      if (mounted) {
        _showMessage('Could not load local history: $error');
      }
    } finally {
      if (mounted) {
        setState(() => isLoadingHistory = false);
      }
    }

    if (mounted && widget.settings.translationMode == 'online') {
      await _syncHistory();
    }
  }

  Future<void> _syncHistory() async {
    if (!mounted ||
        widget.settings.translationMode != 'online' ||
        _historySyncing) {
      return;
    }

    _historySyncing = true;

    try {
      await HistoryStore.sync(
        isOnlineMode: () =>
            mounted && widget.settings.translationMode == 'online',
      );

      if (!mounted) return;

      await _refreshLocalHistory();

      _historySyncErrorShown = false;
    } catch (error) {
      debugPrint('History sync failed: $error');

      if (mounted &&
          widget.settings.translationMode == 'online' &&
          !_historySyncErrorShown) {
        _historySyncErrorShown = true;

        _showMessage(
          'History sync failed. Pending deletions will be retried.',
        );
      }
    } finally {
      _historySyncing = false;
    }
  }

  Future<void> _applySettings(AppSettings next) async {
    setState(() {
      sourceLanguage = next.sourceLanguage;
      targetLanguage = next.targetLanguage;
    });

    try {
      await widget.onSettingsChanged(next);
    } catch (error) {
      if (mounted) {
        _showMessage('Could not save settings: $error');
      }
    }
  }

  Future<void> downloadOfflineModels() async {
    setState(() => isDownloadingOfflineModels = true);

    _showMessage(
      'Downloading offline models. Please stay connected to Wi-Fi.',
    );

    try {
      await offlineTranslation.downloadModels();

      if (mounted) {
        _showMessage('Offline translation models are ready.');
      }
    } catch (error) {
      if (mounted) {
        _showMessage('Model download failed: $error');
      }
    } finally {
      if (mounted) {
        setState(() => isDownloadingOfflineModels = false);
      }
    }
  }

  Future<int?> _showMeaningCheck({
    required String originalText,
    required TranslationResult result,
  }) {
    return showDialog<int>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Meaning Check'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('“$originalText”'),
              const SizedBox(height: 8),
              const Text('Which meaning fits what you intend?'),
              const SizedBox(height: 8),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(result.primaryContext!),
                subtitle: const Text('Most likely'),
                onTap: () => Navigator.pop(dialogContext, 0),
              ),
              for (var i = 0; i < result.alternatives.length; i++)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(result.alternatives[i].context),
                  onTap: () => Navigator.pop(dialogContext, i + 1),
                ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Use most likely'),
          ),
        ],
      ),
    );
  }

  Future<void> translateText() async {
    if (isTranslating || isChangingHistory) return;

    final text = textController.text.trim();
    final translationMode = widget.settings.translationMode;
    final translationTarget = targetLanguage;

    if (text.isEmpty) {
      _showMessage('Enter or scan some text first');
      return;
    }

    final isAuto = sourceLanguage == autoDetect;

    final actualSource =
        isAuto ? LanguageDetector.detect(text) : sourceLanguage;

    if (actualSource == translationTarget) {
      _showMessage(
        isAuto
            ? 'Detected $actualSource. Choose a different target language'
            : 'Choose two different languages',
      );

      if (isAuto) {
        setState(() => detectedLanguage = actualSource);
      }

      return;
    }

    FocusScope.of(context).unfocus();

    setState(() {
      detectedLanguage = isAuto ? actualSource : null;
      isTranslating = true;
      translatedText = '';
    });

    try {
      late final String result;

      if (translationMode == 'offline') {
        result = await offlineTranslation.translate(
          text: text,
          sourceLanguage: actualSource,
          targetLanguage: translationTarget,
        );
      } else {
        final onlineResult = await translationApi.translateWithMeanings(
          text: text,
          sourceLanguage: actualSource,
          targetLanguage: translationTarget,
        );

        if (!mounted) return;

        if (onlineResult.alternatives.isNotEmpty &&
            onlineResult.primaryContext != null) {
          final selectedMeaning = await _showMeaningCheck(
            originalText: text,
            result: onlineResult,
          );

          final selectedIndex = selectedMeaning ?? 0;

          result = selectedIndex == 0
              ? onlineResult.translatedText
              : onlineResult.alternatives[selectedIndex - 1].translation;
        } else {
          result = onlineResult.translatedText;
        }
      }

      if (!mounted) return;

      setState(() {
        translatedText = result;
      });

      if (widget.settings.saveHistory) {
        final languages = '$actualSource → $translationTarget';

        if (translationMode == 'offline') {
          try {
            await HistoryStore.addLocal(
              source: text,
              translation: result,
              languages: languages,
            );

            await _refreshLocalHistory();
          } catch (error) {
            if (mounted) {
              _showMessage(
                'Translation ready, but local history could not be saved: '
                '$error',
              );
            }
          }
        } else if (mounted &&
            widget.settings.translationMode == 'online') {
          try {
            final id = await DatabaseService.saveTranslation(
              sourceLanguage: actualSource,
              targetLanguage: translationTarget,
              sourceText: text,
              translatedText: result,
            );

            await HistoryStore.addRemote(
              id: id,
              source: text,
              translation: result,
              languages: languages,
            );

            await _refreshLocalHistory();
          } catch (error) {
            if (mounted) {
              _showMessage(
                'Translation ready, but history saving could not be '
                'confirmed: $error',
              );
            }
          }

          if (mounted &&
              wasVoiceInput &&
              widget.settings.translationMode == 'online') {
            await DatabaseService.saveVoiceSession(
              sourceLanguage: actualSource,
              targetLanguage: translationTarget,
              transcript: text,
              translatedOutput: result,
              audioPath: null,
            );
          }
        } else {
          if (mounted) {
            _showMessage(
              'Translation ready, but history was not saved because '
              'the mode changed.',
            );
          }
        }
      }

      wasVoiceInput = false;

      if (widget.settings.autoPlayTts) {
        await _playSpeech(result, translationTarget);
      }
    } catch (error) {
      if (mounted) {
        _showMessage('Translation failed: $error');
      }
    } finally {
      if (mounted) {
        setState(() => isTranslating = false);
      }
    }
  }

  Future<void> showImageSourcePicker() async {
    await showModalBottomSheet<void>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.camera_alt_outlined),
              title: const Text('Camera'),
              subtitle: const Text('Take a photo'),
              onTap: () {
                Navigator.pop(sheetContext);
                pickImage(ImageSource.camera);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Gallery'),
              subtitle: const Text('Choose an existing image'),
              onTap: () {
                Navigator.pop(sheetContext);
                pickImage(ImageSource.gallery);
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<bool?> _chooseOfflineOcrScript() {
    return showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Choose image text'),
        content: const Text('Which type of text is in the image?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('English / Filipino'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Chinese'),
          ),
        ],
      ),
    );
  }

  Future<void> pickImage(ImageSource source) async {
    try {
      final image = await imagePicker.pickImage(
        source: source,
        imageQuality: 85,
      );

      if (image == null || !mounted) return;

      setState(() {
        isReadingImage = true;
        translatedText = '';
      });

      _showMessage('Reading text from image...');

      final String extractedText;

      if (widget.settings.translationMode == 'offline') {
        bool? chinese;

        if (sourceLanguage == autoDetect) {
          chinese = await _chooseOfflineOcrScript();

          if (!mounted) return;

          if (chinese == null) {
            setState(() => isReadingImage = false);
            return;
          }
        } else {
          chinese = sourceLanguage == 'Mandarin';
        }

        extractedText = await offlineMedia.extractText(
          image: image,
          chinese: chinese,
        );
      } else {
        extractedText = await translationApi.extractTextFromImage(image);
      }

      if (!mounted) return;

      if (extractedText.trim().isEmpty) {
        setState(() => isReadingImage = false);
        _showMessage('No readable text was found in the image');
        return;
      }

      setState(() {
        textController.text = extractedText;

        textController.selection = TextSelection.collapsed(
          offset: textController.text.length,
        );

        isReadingImage = false;
      });

      if (mounted && widget.settings.translationMode == 'online') {
        await DatabaseService.saveOcrRecord(
          extractedText: extractedText,
          imagePath: image.path,
        );
      }

      if (widget.settings.autoTranslate) {
        _showMessage('Text extracted. Auto-translating...');

        Future.delayed(const Duration(milliseconds: 150), () {
          if (mounted) translateText();
        });
      } else {
        _showMessage('Text extracted');
      }
    } catch (error) {
      if (!mounted) return;

      setState(() => isReadingImage = false);
      _showMessage('OCR failed: $error');
    }
  }

  Future<void> toggleListening() async {
    if (isListening) {
      await speechToText.stop();

      if (mounted) {
        setState(() => isListening = false);
      }

      return;
    }

    try {
      final available = await speechToText.initialize(
        onStatus: (status) {
          if ((status == 'done' || status == 'notListening') && mounted) {
            setState(() => isListening = false);
          }
        },
        onError: (error) {
          if (!mounted) return;

          setState(() => isListening = false);
          _showMessage('Microphone error: ${error.errorMsg}');
        },
      );

      if (!available) {
        _showMessage('Speech recognition is not available on this device');
        return;
      }

      if (!mounted) return;

      setState(() => isListening = true);

      if (sourceLanguage == autoDetect) {
        _showMessage(
          'Tip: pick your spoken language for better voice recognition',
        );
      }

      await speechToText.listen(
        localeId: _speechLocaleFor(sourceLanguage),
        onResult: (result) {
          if (!mounted) return;

          setState(() {
            textController.text = result.recognizedWords;

            textController.selection = TextSelection.collapsed(
              offset: textController.text.length,
            );

            wasVoiceInput = true;
          });

          if (result.finalResult &&
              result.recognizedWords.isNotEmpty &&
              widget.settings.autoTranslate) {
            Future.delayed(const Duration(milliseconds: 150), () {
              if (mounted) translateText();
            });
          }
        },
      );
    } catch (error) {
      if (!mounted) return;

      setState(() => isListening = false);
      _showMessage('Could not start microphone: $error');
    }
  }

  String? _speechLocaleFor(String language) {
    switch (language) {
      case 'Mandarin':
        return 'zh-CN';
      case 'Filipino':
        return 'fil-PH';
      case 'English':
        return 'en-US';
      default:
        return null;
    }
  }

  Future<void> _deleteHistoryItem(TranslationItem item) async {
    if (isLoadingHistory || isChangingHistory || isTranslating) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete translation?'),
        content: Text(
          item.id == null
              ? 'Remove this translation from this phone?'
              : 'Remove this translation? Its server deletion will be '
                  'retried in online mode.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true ||
        !mounted ||
        isLoadingHistory ||
        isChangingHistory ||
        isTranslating) {
      return;
    }

    setState(() => isChangingHistory = true);

    try {
      await HistoryStore.remove(item.localKey);
      await _refreshLocalHistory();

      if (!mounted) return;

      _showMessage(
        item.id == null
            ? 'Translation removed from this phone'
            : 'Translation removed; server deletion will sync online',
      );

      if (widget.settings.translationMode == 'online') {
        _syncHistory();
      }
    } catch (error) {
      if (mounted) {
        _showMessage('Could not delete translation: $error');
      }
    } finally {
      if (mounted) {
        setState(() => isChangingHistory = false);
      }
    }
  }

  Future<void> _confirmClearHistory() async {
    if (isLoadingHistory || isChangingHistory || isTranslating) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Clear cached history?'),
        content: const Text(
          'This removes history currently stored on this phone. '
          'Server copies of cached items will be deleted when online. '
          'Items not yet cached on this phone are not affected.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Clear'),
          ),
        ],
      ),
    );

    if (confirmed != true ||
        !mounted ||
        isLoadingHistory ||
        isChangingHistory ||
        isTranslating) {
      return;
    }

    setState(() => isChangingHistory = true);

    try {
      await HistoryStore.clearCached();
      await _refreshLocalHistory();

      if (!mounted) return;

      _showMessage(
        'Cached history cleared; server deletions will sync online',
      );

      if (widget.settings.translationMode == 'online') {
        _syncHistory();
      }
    } catch (error) {
      if (mounted) {
        _showMessage('Could not clear history: $error');
      }
    } finally {
      if (mounted) {
        setState(() => isChangingHistory = false);
      }
    }
  }

  void _selectLanguage(bool isSource) {
    final options = isSource ? sourceOptions : supportedLanguages;

    showModalBottomSheet<void>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: options.map((language) {
            final selected = isSource
                ? language == sourceLanguage
                : language == targetLanguage;

            return ListTile(
              title: Text(language),
              trailing: selected
                  ? const Icon(
                      Icons.check,
                      color: Color(0xff247cf0),
                    )
                  : null,
              onTap: () {
                Navigator.pop(sheetContext);

                final nextSource = isSource ? language : sourceLanguage;
                final nextTarget = isSource ? targetLanguage : language;

                setState(() {
                  sourceLanguage = nextSource;
                  targetLanguage = nextTarget;
                  detectedLanguage = null;
                });

                _applySettings(
                  widget.settings.copyWith(
                    sourceLanguage: nextSource,
                    targetLanguage: nextTarget,
                  ),
                );
              },
            );
          }).toList(),
        ),
      ),
    );
  }

  void _swapLanguages() {
    if (sourceLanguage == autoDetect) {
      _showMessage('Choose a specific source language to swap');
      return;
    }

    final nextSource = targetLanguage;
    final nextTarget = sourceLanguage;

    setState(() {
      sourceLanguage = nextSource;
      targetLanguage = nextTarget;
      detectedLanguage = null;
    });

    _applySettings(
      widget.settings.copyWith(
        sourceLanguage: nextSource,
        targetLanguage: nextTarget,
      ),
    );
  }

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  String get _sourceColumnTitle {
    if (sourceLanguage == autoDetect) {
      return detectedLanguage == null
          ? 'Auto-detect'
          : 'Detected: $detectedLanguage';
    }

    return sourceLanguage;
  }

  Widget _topBar(String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 10),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Image.asset(
              'assets/images/logo.png',
              width: 36,
              height: 36,
              fit: BoxFit.cover,
            ),
          ),
          const SizedBox(width: 12),
          Text(
            title,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: IndexedStack(
          index: selectedIndex,
          children: [
            _buildHomePage(),
            _buildHistoryPage(),
            _buildSettingsPage(),
          ],
        ),
      ),
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildSpeechControls(),
          NavigationBar(
            selectedIndex: selectedIndex,
            onDestinationSelected: (index) {
              setState(() => selectedIndex = index);
            },
            height: 72,
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.home_outlined),
                selectedIcon: Icon(Icons.home),
                label: 'Home',
              ),
              NavigationDestination(
                icon: Icon(Icons.history),
                label: 'History',
              ),
              NavigationDestination(
                icon: Icon(Icons.settings_outlined),
                selectedIcon: Icon(Icons.settings),
                label: 'Settings',
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildHomePage() {
    final showPinyin = translatedText.isNotEmpty &&
        targetLanguage == 'Mandarin' &&
        _hasChinese(translatedText);

    return Column(
      children: [
        _topBar('Polylingua+'),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18),
          child: Row(
            children: [
              Expanded(
                child: TextButton(
                  onPressed: () => _selectLanguage(true),
                  child: Text(sourceLanguage),
                ),
              ),
              IconButton(
                onPressed: _swapLanguages,
                icon: const Icon(Icons.swap_horiz),
              ),
              Expanded(
                child: TextButton(
                  onPressed: () => _selectLanguage(false),
                  child: Text(targetLanguage),
                ),
              ),
            ],
          ),
        ),
        const Divider(height: 1),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(18),
            child: Column(
              children: [
                SizedBox(
                  height: 225,
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(_sourceColumnTitle),
                            Expanded(
                              child: TextField(
                                controller: textController,
                                maxLines: null,
                                expands: true,
                                textAlignVertical: TextAlignVertical.top,
                                decoration: const InputDecoration(
                                  hintText: 'Enter text or scan an image',
                                  border: InputBorder.none,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const VerticalDivider(width: 28),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(targetLanguage),
                            Expanded(
                              child: Stack(
                                children: [
                                  SingleChildScrollView(
                                    padding: const EdgeInsets.only(bottom: 44),
                                    child: isTranslating
                                        ? const CircularProgressIndicator(
                                            strokeWidth: 2,
                                          )
                                        : Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                translatedText.isEmpty
                                                    ? 'Translation'
                                                    : translatedText,
                                                style: const TextStyle(
                                                  color: Color(0xff247cf0),
                                                ),
                                              ),
                                              if (showPinyin) ...[
                                                const SizedBox(height: 4),
                                                Text(
                                                  _toPinyin(translatedText),
                                                  style: const TextStyle(
                                                    fontStyle: FontStyle.italic,
                                                  ),
                                                ),
                                              ],
                                            ],
                                          ),
                                  ),
                                  if (translatedText.isNotEmpty)
                                    Positioned(
                                      right: 0,
                                      bottom: 0,
                                      child: IconButton(
                                        tooltip: 'Play translation',
                                        onPressed: () =>
                                            speakTranslation(translatedText),
                                        icon: const Icon(
                                          Icons.volume_up_outlined,
                                          color: Color(0xff247cf0),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: isTranslating ||
                            isReadingImage ||
                            isChangingHistory
                        ? null
                        : translateText,
                    child: isReadingImage
                        ? const Text('Reading image...')
                        : isTranslating
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Text('Translate'),
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: _actionCard(
                        icon: Icons.camera_alt_outlined,
                        label: 'Camera',
                        onTap: showImageSourcePicker,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: _actionCard(
                        icon: isListening ? Icons.stop : Icons.mic_none,
                        label: isListening ? 'Stop' : 'Voice',
                        onTap: toggleListening,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _actionCard({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        height: 96,
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: Theme.of(context).dividerColor,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: const Color(0xff247cf0)),
            const SizedBox(height: 8),
            Text(label),
          ],
        ),
      ),
    );
  }

  Widget _buildHistoryPage() {
    final historyBusy =
        isLoadingHistory || isChangingHistory || isTranslating;

    return Column(
      children: [
        _topBar('History'),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton.icon(
            onPressed: history.isEmpty || historyBusy
                ? null
                : _confirmClearHistory,
            icon: const Icon(Icons.delete_outline),
            label: const Text('Clear'),
          ),
        ),
        Expanded(
          child: isLoadingHistory && history.isEmpty
              ? const Center(
                  child: CircularProgressIndicator(),
                )
              : history.isEmpty
                  ? const Center(
                      child: Text('No translation history'),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      itemCount: history.length,
                      itemBuilder: (context, index) {
                        final item = history[index];

                        final target = item.languages.split(' → ').last;

                        final showPinyin = target == 'Mandarin' &&
                            _hasChinese(item.translation);

                        return Card(
                          child: ListTile(
                            title: Text(item.source),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  item.translation,
                                  style: const TextStyle(
                                    color: Color(0xff247cf0),
                                  ),
                                ),
                                if (showPinyin)
                                  Text(_toPinyin(item.translation)),
                                Text(item.languages),
                              ],
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  tooltip: 'Play translation',
                                  icon: const Icon(
                                    Icons.volume_up_outlined,
                                  ),
                                  onPressed: () =>
                                      _speakHistoryTranslation(item),
                                ),
                                IconButton(
                                  tooltip: 'Delete translation',
                                  icon: const Icon(Icons.delete_outline),
                                  onPressed: historyBusy
                                      ? null
                                      : () => _deleteHistoryItem(item),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
        ),
      ],
    );
  }

  Widget _buildSettingsPage() {
    final s = widget.settings;

    Widget heading(String title) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(4, 16, 4, 6),
        child: Text(
          title,
          style: const TextStyle(
            color: Color(0xff247cf0),
            fontSize: 11,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.5,
          ),
        ),
      );
    }

    Widget dropdown(
      String value,
      List<String> options,
      ValueChanged<String> onChanged, {
      String Function(String)? label,
    }) {
      return DropdownButton<String>(
        value: options.contains(value) ? value : options.first,
        items: options
            .map(
              (option) => DropdownMenuItem(
                value: option,
                child: Text(label?.call(option) ?? option),
              ),
            )
            .toList(),
        onChanged: (value) {
          if (value != null) onChanged(value);
        },
      );
    }

    String capitalize(String value) {
      return value.isEmpty
          ? value
          : value[0].toUpperCase() + value.substring(1);
    }

    return Column(
      children: [
        _topBar('Settings'),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            children: [
              heading('APPEARANCE'),
              Card(
                child: Column(
                  children: [
                    ListTile(
                      title: const Text('Theme'),
                      trailing: dropdown(
                        s.themeMode.toLowerCase(),
                        const ['system', 'light', 'dark'],
                        (value) => _applySettings(
                          s.copyWith(themeMode: value),
                        ),
                        label: capitalize,
                      ),
                    ),
                    ListTile(
                      title: Text(
                        'Font size (${s.fontScale.toStringAsFixed(1)}x)',
                      ),
                      subtitle: Slider(
                        min: 0.8,
                        max: 1.5,
                        divisions: 7,
                        value: s.fontScale,
                        onChanged: (value) => _applySettings(
                          s.copyWith(fontScale: value),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              heading('SPEECH'),
              Card(
                child: Column(
                  children: [
                    SwitchListTile(
                      title: const Text('Auto-play translation'),
                      value: s.autoPlayTts,
                      onChanged: (value) => _applySettings(
                        s.copyWith(autoPlayTts: value),
                      ),
                    ),
                    ListTile(
                      title: Text(
                        'Speech speed (${s.speechRate.toStringAsFixed(2)}x)',
                      ),
                      subtitle: Slider(
                        min: 0.5,
                        max: 1.5,
                        divisions: 10,
                        value: s.speechRate.clamp(0.5, 1.5),
                        onChanged: (value) => _applySettings(
                          s.copyWith(speechRate: value),
                        ),
                      ),
                    ),
                    ListTile(
                      title: const Text('Voice'),
                      trailing: dropdown(
                        s.preferredVoice.toLowerCase(),
                        const ['female', 'male'],
                        (value) => _applySettings(
                          s.copyWith(preferredVoice: value),
                        ),
                        label: capitalize,
                      ),
                    ),
                  ],
                ),
              ),
              heading('TRANSLATING'),
              Card(
                child: SwitchListTile(
                  title: const Text('Auto-translate after OCR or Voice'),
                  value: s.autoTranslate,
                  onChanged: (value) => _applySettings(
                    s.copyWith(autoTranslate: value),
                  ),
                ),
              ),
              heading('TRANSLATION MODE'),
              Card(
                child: Column(
                  children: [
                    ListTile(
                      title: const Text('Translation mode'),
                      trailing: dropdown(
                        s.translationMode,
                        const ['online', 'offline'],
                        (value) => _applySettings(
                          s.copyWith(translationMode: value),
                        ),
                        label: capitalize,
                      ),
                    ),
                    ListTile(
                      leading: const Icon(Icons.download_outlined),
                      title: const Text('Download offline models'),
                      subtitle: Text(
                        isDownloadingOfflineModels
                            ? 'Downloading...'
                            : 'Connect to Wi-Fi before downloading',
                      ),
                      onTap: isDownloadingOfflineModels
                          ? null
                          : downloadOfflineModels,
                    ),
                  ],
                ),
              ),
              heading('HISTORY'),
              Card(
                child: Column(
                  children: [
                    SwitchListTile(
                      title: const Text('Save translation history'),
                      value: s.saveHistory,
                      onChanged: (value) => _applySettings(
                        s.copyWith(saveHistory: value),
                      ),
                    ),
                    ListTile(
                      leading: const Icon(Icons.delete_outline),
                      title: const Text('Clear history'),
                      onTap: isLoadingHistory ||
                              isChangingHistory ||
                              isTranslating
                          ? null
                          : _confirmClearHistory,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class TranslationItem {
  final String localKey;
  final int? id;
  final String source;
  final String translation;
  final String languages;

  const TranslationItem({
    required this.localKey,
    this.id,
    required this.source,
    required this.translation,
    required this.languages,
  });
}