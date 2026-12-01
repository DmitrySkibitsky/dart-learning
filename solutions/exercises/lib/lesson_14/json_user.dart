// Exercise 3: validate decoded JSON with patterns.

/// A user read from JSON.
typedef User = ({String name, int age, List<String> tags});

/// Reads a user from decoded JSON such as
/// `{"name": "Ann", "age": 31, "tags": ["admin"]}`.
///
/// Returns null unless:
/// - [json] is a map;
/// - `name` is a non-empty string;
/// - `age` is an int from 0 to 150;
/// - `tags`, when present, is a list of strings (missing `tags` gives an
///   empty list).
///
/// Other keys are ignored. Write it with a map pattern and `if-case` or a
/// switch, not with `containsKey` and `is` checks one by one.
User? parseUser(Object? json) {
  if (json case {'name': String name, 'age': int age && >= 0 && <= 150}
      when name.isNotEmpty) {
    final tags = switch (json) {
      {'tags': final List<Object?> raw} when raw.every((t) => t is String) =>
        raw.cast<String>().toList(),
      {'tags': _} => null,
      _ => <String>[],
    };
    if (tags == null) return null;
    return (name: name, age: age, tags: tags);
  }
  return null;
}
