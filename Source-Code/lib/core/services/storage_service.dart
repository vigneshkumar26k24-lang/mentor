import 'package:shared_preferences/shared_preferences.dart';

/// Abstraction for key-value persistence.
abstract interface class StorageService {
  Future<String?> readString(String key);
  Future<void> writeString(String key, String value);
  Future<void> remove(String key);
  Future<void> clear();
}

/// Persistent storage implementation backed by `shared_preferences`
/// (`SharedPreferencesAsync` works across both Android and Web).
class SharedPreferencesStorageService implements StorageService {
  SharedPreferencesStorageService({SharedPreferencesAsync? prefs})
      : _prefs = prefs ?? SharedPreferencesAsync();

  final SharedPreferencesAsync _prefs;

  @override
  Future<String?> readString(String key) {
    return _prefs.getString(key);
  }

  @override
  Future<void> writeString(String key, String value) {
    return _prefs.setString(key, value);
  }

  @override
  Future<void> remove(String key) {
    return _prefs.remove(key);
  }

  @override
  Future<void> clear() {
    return _prefs.clear();
  }
}

/// Lightweight in-memory implementation used for unit and widget tests.
class InMemoryStorageService implements StorageService {
  final Map<String, String> _store = <String, String>{};

  @override
  Future<String?> readString(String key) async {
    return _store[key];
  }

  @override
  Future<void> writeString(String key, String value) async {
    _store[key] = value;
  }

  @override
  Future<void> remove(String key) async {
    _store.remove(key);
  }

  @override
  Future<void> clear() async {
    _store.clear();
  }
}
