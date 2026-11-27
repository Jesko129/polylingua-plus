import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

String? _cachedDeviceId;

Future<String> getOrCreateDeviceId() async {
  if (_cachedDeviceId != null) return _cachedDeviceId!;

  final prefs = await SharedPreferences.getInstance();
  const key = 'device_id';

  String? id = prefs.getString(key);

  if (id == null || id.isEmpty) {
    id = const Uuid().v4();
    await prefs.setString(key, id);
  }

  _cachedDeviceId = id;
  return id;
}