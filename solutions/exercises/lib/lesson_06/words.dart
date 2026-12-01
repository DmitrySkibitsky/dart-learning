/// Exercise 2a: how often each word occurs in [text].
///
/// A word is a run of the letters `a`–`z` and digits, compared case-insensitively and
/// stored in lower case. The map lists the words in the order they first appear.
Map<String, int> wordFrequencies(String text) {
  final counts = <String, int>{};
  for (final match in RegExp('[a-z0-9]+').allMatches(text.toLowerCase())) {
    final word = match[0]!;
    counts[word] = (counts[word] ?? 0) + 1;
  }
  return counts;
}

/// Exercise 2b: the [n] most frequent words of [frequencies]: by count, highest first;
/// equal counts alphabetically. Fewer when there are fewer words. Does not change
/// [frequencies].
List<String> topWords(Map<String, int> frequencies, int n) {
  final entries = frequencies.entries.toList()
    ..sort((a, b) {
      final byCount = b.value.compareTo(a.value);
      return byCount != 0 ? byCount : a.key.compareTo(b.key);
    });
  return [for (final entry in entries.take(n)) entry.key];
}
