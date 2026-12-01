// Exercise 2: functions that return several values as records.

/// The smallest, the largest and the mean of [values].
///
/// Throws an [ArgumentError] when [values] is empty.
({int min, int max, double mean}) stats(List<int> values) {
  if (values.isEmpty) throw ArgumentError.value(values, 'values', 'is empty');
  var min = values.first, max = values.first, sum = 0;
  for (final v in values) {
    if (v < min) min = v;
    if (v > max) max = v;
    sum += v;
  }
  return (min: min, max: max, mean: sum / values.length);
}

/// Splits [text] at the first occurrence of [separator]:
/// `splitOnce('a=b=c', '=')` is `('a', 'b=c')`.
///
/// Returns null when [separator] does not occur in [text].
(String, String)? splitOnce(String text, String separator) {
  final at = text.indexOf(separator);
  if (at < 0) return null;
  return (text.substring(0, at), text.substring(at + separator.length));
}

/// Counts how many times each pair of neighbours occurs in [items]:
/// `['a', 'b', 'a', 'b']` gives `{('a', 'b'): 2, ('b', 'a'): 1}`.
///
/// Records are compared by value, so they work as map keys.
Map<(T, T), int> countPairs<T>(List<T> items) {
  final counts = <(T, T), int>{};
  for (var i = 1; i < items.length; i++) {
    final pair = (items[i - 1], items[i]);
    counts[pair] = (counts[pair] ?? 0) + 1;
  }
  return counts;
}
