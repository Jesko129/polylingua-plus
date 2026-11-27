import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sherpa_onnx/sherpa_onnx.dart' as sherpa;

class BundledTtsService {
  final AudioPlayer _player = AudioPlayer();
  final Map<String, Future<Directory>> _assetDirectories = {};

  Future<void> _pending = Future<void>.value();
  int _requestId = 0;
  bool _disposed = false;

  Stream<void> get onPlaybackComplete => _player.onPlayerComplete;

  Future<Directory> _prepareAssets(String language) async {
    final folder = language == 'Mandarin' ? 'mandarin' : 'tagalog';
    final prefix = 'assets/tts/$folder/';
    final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
    final assets = manifest
        .listAssets()
        .where((asset) => asset.startsWith(prefix))
        .toList();

    if (assets.isEmpty) {
      throw StateError('No bundled $language TTS assets were found.');
    }

    final requiredFiles = language == 'Mandarin'
        ? [
            'model.onnx',
            'tokens.txt',
            'lexicon.txt',
            'phone.fst',
            'date.fst',
            'number.fst',
          ]
        : ['model.onnx', 'tokens.txt'];

    for (final name in requiredFiles) {
      if (!assets.contains('$prefix$name')) {
        throw StateError('Missing bundled TTS asset: $prefix$name');
      }
    }

    final support = await getApplicationSupportDirectory();
    final directory = Directory('${support.path}/tts/$folder');
    final marker = File('${directory.path}/.assets_version_1');

    if (await marker.exists()) return directory;

    await directory.create(recursive: true);

    for (final asset in assets) {
      final relativePath = asset.substring(prefix.length);
      final destination = File('${directory.path}/$relativePath');
      await destination.parent.create(recursive: true);

      final data = await rootBundle.load(asset);
      final temporary = File('${destination.path}.tmp');
      await temporary.writeAsBytes(
        data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
        flush: true,
      );

      if (await destination.exists()) {
        await destination.delete();
      }
      await temporary.rename(destination.path);
    }

    await marker.writeAsString('1', flush: true);
    return directory;
  }

  Future<void> speak({
    required String text,
    required String language,
    required double speed,
  }) async {
    if (_disposed) {
      throw StateError('The bundled TTS service has been disposed.');
    }

    if (language != 'Filipino' && language != 'Mandarin') {
      throw UnsupportedError('No bundled voice is available for $language.');
    }

    final cleaned = text.trim();
    if (cleaned.isEmpty) {
      throw ArgumentError('There is no translation to play.');
    }

    final requestId = ++_requestId;
    final previous = _pending;

    final job = previous.then((_) async {
      if (_disposed || requestId != _requestId) return;

      await _player.stop();

      final directoryFuture = _assetDirectories.putIfAbsent(
        language,
        () => _prepareAssets(language),
      );

      late final Directory directory;
      try {
        directory = await directoryFuture;
      } catch (_) {
        _assetDirectories.remove(language);
        rethrow;
      }

      if (_disposed || requestId != _requestId) return;

      final mandarin = language == 'Mandarin';
      final ruleFsts = mandarin
          ? [
              '${directory.path}/phone.fst',
              '${directory.path}/date.fst',
              '${directory.path}/number.fst',
            ].join(',')
          : '';

      final wav = await compute(_generateWav, {
        'directory': directory.path,
        'mandarin': mandarin,
        'ruleFsts': ruleFsts,
        'text': cleaned,
        'speed': speed.clamp(0.5, 1.5).toDouble(),
      });

      if (_disposed || requestId != _requestId) return;

      await _player.play(BytesSource(wav, mimeType: 'audio/wav'));
    });

    _pending = job.then<void>(
      (_) {},
      onError: (Object error, StackTrace stackTrace) {},
    );

    await job;
  }

  Future<void> pause() async {
    if (_disposed) {
      throw StateError('The bundled TTS service has been disposed.');
    }

    await _player.pause();
  }

  Future<void> resume() async {
    if (_disposed) {
      throw StateError('The bundled TTS service has been disposed.');
    }

    await _player.resume();
  }

  Future<void> stop() async {
    _requestId++;
    await _player.stop();
  }

  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    _requestId++;

    await _player.stop();
    await _pending;
    await _player.dispose();
  }
}

Uint8List _generateWav(Map<String, Object> request) {
  sherpa.initBindings();

  final directory = request['directory'] as String;
  final mandarin = request['mandarin'] as bool;

  final config = sherpa.OfflineTtsConfig(
    ruleFsts: request['ruleFsts'] as String,
    model: sherpa.OfflineTtsModelConfig(
      vits: sherpa.OfflineTtsVitsModelConfig(
        model: '$directory/model.onnx',
        tokens: '$directory/tokens.txt',
        lexicon: mandarin ? '$directory/lexicon.txt' : '',
        dictDir: mandarin ? '$directory/dict' : '',
      ),
      numThreads: 2,
      provider: 'cpu',
    ),
  );

  final tts = sherpa.OfflineTts(config);

  try {
    final audio = tts.generate(
      text: request['text'] as String,
      sid: 0,
      speed: request['speed'] as double,
    );

    if (audio.samples.isEmpty || audio.sampleRate <= 0) {
      throw StateError('The TTS model did not generate audio.');
    }

    return _encodeWav(audio.samples, audio.sampleRate);
  } finally {
    tts.free();
  }
}

Uint8List _encodeWav(Float32List samples, int sampleRate) {
  final dataLength = samples.length * 2;
  final bytes = Uint8List(44 + dataLength);
  final header = ByteData.sublistView(bytes);

  bytes.setRange(0, 4, 'RIFF'.codeUnits);
  header.setUint32(4, 36 + dataLength, Endian.little);
  bytes.setRange(8, 12, 'WAVE'.codeUnits);
  bytes.setRange(12, 16, 'fmt '.codeUnits);
  header.setUint32(16, 16, Endian.little);
  header.setUint16(20, 1, Endian.little);
  header.setUint16(22, 1, Endian.little);
  header.setUint32(24, sampleRate, Endian.little);
  header.setUint32(28, sampleRate * 2, Endian.little);
  header.setUint16(32, 2, Endian.little);
  header.setUint16(34, 16, Endian.little);
  bytes.setRange(36, 40, 'data'.codeUnits);
  header.setUint32(40, dataLength, Endian.little);

  for (var i = 0; i < samples.length; i++) {
    final sample = samples[i].clamp(-1.0, 1.0);
    header.setInt16(44 + i * 2, (sample * 32767).round(), Endian.little);
  }

  return bytes;
}