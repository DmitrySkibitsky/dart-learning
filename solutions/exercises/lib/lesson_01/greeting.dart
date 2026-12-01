/// Exercise 1: a greeting for the names given on the command line.
///
/// - no names, or only blank ones: `Hello, world!`
/// - one name: `Hello, Ann!`
/// - two: `Hello, Ann and Bob!`
/// - three or more: `Hello, Ann, Bob and Eve!`
///
/// Names are trimmed; names that are empty after trimming are skipped.
String greeting(List<String> names) {
  final cleaned = [
    for (final name in names)
      if (name.trim().isNotEmpty) name.trim(),
  ];
  if (cleaned.isEmpty) return 'Hello, world!';
  if (cleaned.length == 1) return 'Hello, ${cleaned.single}!';
  final head = cleaned.sublist(0, cleaned.length - 1).join(', ');
  return 'Hello, $head and ${cleaned.last}!';
}
