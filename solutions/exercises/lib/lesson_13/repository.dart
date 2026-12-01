// Exercise 5: an F-bounded type and a repository built on it.

/// Something stored in a [Repository].
///
/// `T extends Entity<T>` lets [withId] return the concrete type: a `User`
/// declared as `class User extends Entity<User>` gets back a `User`, not an
/// `Entity`.
abstract class Entity<T extends Entity<T>> {
  /// The id, or null before the first save.
  String? get id;

  /// A copy of this entity with [id] set.
  T withId(String id);
}

/// An in-memory store of entities of one type.
class Repository<T extends Entity<T>> {
  // A LinkedHashMap (the default) keeps insertion order, and replacing a
  // value keeps the key's position.
  final _items = <String, T>{};
  var _lastId = 0;

  /// Stores [entity] and returns what was stored.
  ///
  /// An entity without an id gets the next one: `'1'`, `'2'`, ... counting
  /// from 1 per repository, skipping ids already in use. An entity with an id
  /// replaces the stored one with that id, or is added if there is none.
  T save(T entity) {
    final stored = entity.id == null ? entity.withId(_nextId()) : entity;
    _items[stored.id!] = stored;
    return stored;
  }

  String _nextId() {
    String id;
    do {
      id = '${++_lastId}';
    } while (_items.containsKey(id));
    return id;
  }

  /// The entity with [id], or null.
  T? find(String id) => _items[id];

  /// Every stored entity, in the order of their first save.
  List<T> all() => List.unmodifiable(_items.values);

  /// Removes the entity with [id]; returns whether there was one.
  bool remove(String id) => _items.remove(id) != null;
}
