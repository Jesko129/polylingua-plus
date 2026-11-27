import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sherpa_onnx/sherpa_onnx.dart' as sherpa;

class TagalogTtsService {
  final AudioPlayer _player = AudioPlayer();

  Future<void> _pending = Future<void>.value();
  Future<List<String>>? _assetsFuture;
  int _requestId = 0;
  bool _disposed = false;

  Future<List<String>> _prepareAssets() async {
    final supportDirectory = await getApplicationSupportDirectory();
    final directory = Directory('${supportDirectory.path}/tagalog_tts');
    await directory.create(recursive: true);

    final paths = <String>[];

    for (final name in ['model.onnx', 'tokens.txt']) {
      final data = await rootBundle.load('assets/tts/tagalog/$name');
      final file = File('${directory.path}/$name');
      final temporaryFile = File('${directory.path}/$name.tmp');

      await temporaryFile.writeAsBytes(
        data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
        flush: true,
      );
      await temporaryFile.rename(file.path);
      paths.add(file.path);
    }

    return paths;
  }

  Future<void> speak(String text, double speed) async {
    if (_disposed) {
      throw StateError('The Tagalog speech service has been disposed.');
    }

    final requestId = ++_requestId;
    final previous = _pending;

    final job = previous.then((_) async {
      if (_disposed || requestId != _requestId) return;

      await _player.stop();

      late final List<String> paths;
      try {
        paths = await (_assetsFuture ??= _prepareAssets());
      } catch (_) {
        _assetsFuture = null;
        rethrow;
      }

      if (_disposed || requestId != _requestId) return;

      final wav = await compute(_generateTagalogWav, {
        'model': paths[0],
        'tokens': paths[1],
        'text': text,
        'speed': speed.clamp(0.5, 1.5).toDouble(),
      });

      if (_disposed || requestId != _requestId) return;

      await _player.play(BytesSource(wav, mimeType: 'audio/wav'));

      if (_disposed || requestId != _requestId) {
        await _player.stop();
      }
    });

    // Keep later requests usable if this request fails. Its caller still
    // receives the error through `await job`.
    _pending = job.then<void>(
      (_) {},
      onError: (Object error, StackTrace stackTrace) {},
    );

    await job;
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

Uint8List _generateTagalogWav(Map<String, Object> request) {
  sherpa.initBindings();

  final config = sherpa.OfflineTtsConfig(
    model: sherpa.OfflineTtsModelConfig(
      vits: sherpa.OfflineTtsVitsModelConfig(
        model: request['model'] as String,
        tokens: request['tokens'] as String,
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
      throw StateError('The Tagalog model did not generate audio.');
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