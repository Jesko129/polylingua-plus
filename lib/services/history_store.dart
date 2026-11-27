import 'dart:async';
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import 'device_service.dart';

class HistoryStore {
  static const String _storageKey = 'polylingua_history_cache_v1';

  static Future<void> _tail = Future<void>.value();

  static Future<T> _locked<T>(
    Future<T> Function() action,
  ) {
    final completer = Completer<T>();

    _tail = _tail.then((_) async {
      try {
        completer.complete(await action());
      } catch (error, stackTrace) {
        completer.completeError(error, stackTrace);
      }
    });

    return completer.future;
  }

  static Future<Map<String, dynamic>> _read() async {
    final prefs = await SharedPreferences.getInstance();
    final json = prefs.getString(_storageKey);

    if (json == null) {
      return {
        'items': <dynamic>[],
        'pendingDeletes': <dynamic>[],
      };
    }

    final decoded = jsonDecode(json);

    if (decoded is! Map<String, dynamic> ||
        decoded['items'] is! List ||
        decoded['pendingDeletes'] is! List) {
      throw const FormatException('The local history cache is invalid.');
    }

    return decoded;
  }

  static Future<void> _write(Map<String, dynamic> data) async {
    final prefs = await SharedPreferences.getInstance();
    final saved = await prefs.setString(_storageKey, jsonEncode(data));

    if (!saved) {
      throw StateError('Could not save history on this device.');
    }
  }

  static List<Map<String, dynamic>> _items(Map<String, dynamic> data) {
    return (data['items'] as List)
        .map((item) => Map<String, dynamic>.from(item as Map))
        .toList();
  }

  static List<int> _pendingDeletes(Map<String, dynamic> data) {
    return (data['pendingDeletes'] as List)
        .map((id) => id as int)
        .toList();
  }

  static Future<List<Map<String, dynamic>>> load() {
    return _locked(() async {
      final data = await _read();
      final items = _items(data);

      items.sort(
        (a, b) => (b['createdAt'] as String)
            .compareTo(a['createdAt'] as String),
      );

      return items;
    });
  }

  static Future<void> addLocal({
    required String source,
    required String translation,
    required String languages,
  }) {
    return _locked(() async {
      final data = await _read();
      final items = _items(data);

      items.add({
        'key': 'local:${const Uuid().v4()}',
        'remoteId': null,
        'source': source,
        'translation': translation,
        'languages': languages,
        'createdAt': DateTime.now().toUtc().toIso8601String(),
      });

      data['items'] = items;
      await _write(data);
    });
  }

  static Future<void> addRemote({
    required int id,
    required String source,
    required String translation,
    required String languages,
  }) {
    return _locked(() async {
      final data = await _read();
      final items = _items(data);
      final pendingDeletes = _pendingDeletes(data);

      if (pendingDeletes.contains(id)) return;

      items.removeWhere((item) => item['remoteId'] == id);

      items.add({
        'key': 'remote:$id',
        'remoteId': id,
        'source': source,
        'translation': translation,
        'languages': languages,
        'createdAt': DateTime.now().toUtc().toIso8601String(),
      });

      data['items'] = items;
      await _write(data);
    });
  }

  static Future<void> remove(String key) {
    return _locked(() async {
      final data = await _read();
      final items = _items(data);
      final pendingDeletes = _pendingDeletes(data).toSet();

      final matching = items.where((item) => item['key'] == key).toList();

      if (matching.isEmpty) return;

      final remoteId = matching.first['remoteId'];
      if (remoteId is int) {
        pendingDeletes.add(remoteId);
      }

      items.removeWhere((item) => item['key'] == key);

      data['items'] = items;
      data['pendingDeletes'] = pendingDeletes.toList();
      await _write(data);
    });
  }

  static Future<void> clearCached() {
    return _locked(() async {
      final data = await _read();
      final pendingDeletes = _pendingDeletes(data).toSet();

      for (final item in _items(data)) {
        final remoteId = item['remoteId'];
        if (remoteId is int) {
          pendingDeletes.add(remoteId);
        }
      }

      data['items'] = <dynamic>[];
      data['pendingDeletes'] = pendingDeletes.toList();
      await _write(data);
    });
  }

  static Future<List<int>> _queuedDeletes() {
    return _locked(() async {
      final data = await _read();
      return _pendingDeletes(data);
    });
  }

  static Future<void> _confirmDeleted(int id) {
    return _locked(() async {
      final data = await _read();
      final pendingDeletes = _pendingDeletes(data);

      pendingDeletes.remove(id);

      data['pendingDeletes'] = pendingDeletes;
      await _write(data);
    });
  }

  static Future<void> _mergeRemote(
    List<Map<String, dynamic>> rows,
  ) {
    return _locked(() async {
      final data = await _read();
      final items = _items(data);
      final pendingDeletes = _pendingDeletes(data).toSet();

      final byKey = <String, Map<String, dynamic>>{
        for (final item in items) item['key'] as String: item,
      };

      for (final row in rows) {
        final id = row['id'];

        if (id is! int) {
          throw StateError('A history row has an invalid ID.');
        }

        if (pendingDeletes.contains(id)) continue;

        final key = 'remote:$id';
        final existing = byKey[key];

        final rawDate = row['created_at']?.toString();
        final parsedDate = rawDate == null ? null : DateTime.tryParse(rawDate);

        byKey[key] = {
          'key': key,
          'remoteId': id,
          'source': row['source_text']?.toString() ?? '',
          'translation': row['translated_text']?.toString() ?? '',
          'languages':
              '${row['source_language']} → ${row['target_language']}',
          'createdAt': existing?['createdAt'] ??
              parsedDate?.toUtc().toIso8601String() ??
              DateTime.now().toUtc().toIso8601String(),
        };
      }

      data['items'] = byKey.values.toList();
      await _write(data);
    });
  }

  /// Applies queued deletions, then caches current Supabase history.
  ///
  /// Call only while online mode is selected. The callback is checked before
  /// each request so a mode change prevents additional requests from starting.
  static Future<void> sync({
    required bool Function() isOnlineMode,
  }) async {
    if (!isOnlineMode()) return;

    final deviceId = await getOrCreateDeviceId();
    final supabase = Supabase.instance.client;

    for (final id in await _queuedDeletes()) {
      if (!isOnlineMode()) return;

      final deleted = await supabase
          .from('translations')
          .delete()
          .eq('device_id', deviceId)
          .eq('id', id)
          .select('id');

      if (deleted.isEmpty) {
        if (!isOnlineMode()) return;

        // A previous delete may have succeeded even if its response was lost.
        final remaining = await supabase
            .from('translations')
            .select('id')
            .eq('device_id', deviceId)
            .eq('id', id)
            .maybeSingle();

        if (remaining != null) {
          throw StateError('Could not delete history item $id.');
        }
      }

      await _confirmDeleted(id);
    }

    final rows = <Map<String, dynamic>>[];
    int? lastId;

    while (isOnlineMode()) {
      final query = supabase
          .from('translations')
          .select()
          .eq('device_id', deviceId);

      final page = lastId == null
          ? await query.order('id').limit(250)
          : await query.gt('id', lastId).order('id').limit(250);

      if (page.isEmpty) break;

      final pageRows = List<Map<String, dynamic>>.from(page);
      final nextId = pageRows.last['id'];

      if (nextId is! int || (lastId != null && nextId <= lastId)) {
        throw StateError('Could not read the next history page.');
      }

      rows.addAll(pageRows);
      lastId = nextId;
    }

    if (!isOnlineMode()) return;

    await _mergeRemote(rows);
  }
}