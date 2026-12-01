import 'dart:isolate';

/// How many times [wordCount] ran in this isolate.
int wordCountCalls = 0;

/// Counts the words of [text], case-insensitively. Already written: use it, do not change it.
Map<String, int> wordCount(String text) {
  wordCountCalls++;
  final counts = <String, int>{};
  for (final match in RegExp(r"[\p{L}\p{N}']+", unicode: true).allMatches(text.toLowerCase())) {
    counts.update(match[0]!, (n) => n + 1, ifAbsent: () => 1);
  }
  return counts;
}

/// Exercise 2: runs [wordCount] on [text] in another isolate and returns its result.
Future<Map<String, int>> wordCountInBackground(String text) =>
    Isolate.run(() => wordCount(text));
