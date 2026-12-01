// Exercise 2: functions that return several values as records.

/// The smallest, the largest and the mean of [values].
///
/// Throws an [ArgumentError] when [values] is empty.
({int min, int max, double mean}) stats(List<int> values) =>
    throw UnimplementedError('lesson 14, exercise 2');

/// Splits [text] at the first occurrence of [separator]:
/// `splitOnce('a=b=c', '=')` is `('a', 'b=c')`.
///
/// Returns null when [separator] does not occur in [text].
(String, String)? splitOnce(String text, String separator) =>
    throw UnimplementedError('lesson 14, exercise 2');

/// Counts how many times each pair of neighbours occurs in [items]:
/// `['a', 'b', 'a', 'b']` gives `{('a', 'b'): 2, ('b', 'a'): 1}`.
///
/// Records are compared by value, so they work as map keys.
Map<(T, T), int> countPairs<T>(List<T> items) =>
    throw UnimplementedError('lesson 14, exercise 2');
