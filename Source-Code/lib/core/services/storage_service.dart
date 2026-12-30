/// Abstraction for key-value persistence.
///
/// Swap [InMemoryStorageService] with a `shared_preferences` or secure
/// storage implementation in future phases without modifying feature code.
abstract interface class StorageService {
  Future<String?> readString(String key);
  Future<void> writeString(String key, String value);
  Future<void> remove(String key);
  Future<void> clear();
}

/// Lightweight in-memory implementation used for Phase 1 and tests.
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
