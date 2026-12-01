/// A key-value store. Given code for exercise 5: [Storage] and [MemoryStorage] stay as they
/// are; write the two mixins below.
abstract class Storage {
  String? read(String key);
  void write(String key, String value);
}

/// Keeps the data in a map and counts how often [read] reaches it.
class MemoryStorage extends Storage {
  final Map<String, String> _data = {};
  int backendReads = 0;

  @override
  String? read(String key) {
    backendReads++;
    return _data[key];
  }

  @override
  void write(String key, String value) => _data[key] = value;
}

/// Exercise 5a: remembers what [read] returned (a missing key too), so the next read of the
/// same key does not reach the storage below. [write] goes through to the storage below and
/// keeps the cache right. [invalidate] forgets one key.
///
/// Works on top of any [Storage]: it may only call the storage below through `super`.
mixin Caching on Storage {
  final Map<String, String?> _cache = {};

  @override
  String? read(String key) => _cache.putIfAbsent(key, () => super.read(key));

  @override
  void write(String key, String value) {
    super.write(key, value);
    _cache[key] = value;
  }

  void invalidate(String key) => _cache.remove(key);
}

/// Exercise 5b: records every call that reaches it in [log] (`read <key>`,
/// `write <key>`), then passes the call on.
mixin Logging on Storage {
  final List<String> log = [];

  @override
  String? read(String key) {
    log.add('read $key');
    return super.read(key);
  }

  @override
  void write(String key, String value) {
    log.add('write $key');
    super.write(key, value);
  }
}

/// Logs every call, then caches: `log` shows every read, even those the cache answers.
class LoggedCachedStorage extends MemoryStorage with Caching, Logging {}

/// Caches, then logs: `log` shows only the reads that missed the cache.
class CachedLoggedStorage extends MemoryStorage with Logging, Caching {}
