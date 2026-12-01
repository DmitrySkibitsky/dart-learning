class Tag {
  const Tag(this.name);
  final String name;
}

/// The scenario of exercise 1. Do not change it: predict what it returns.
List<bool> scenarioIdentical() {
  final s = 'a';
  return [
    identical(const Tag('x'), const Tag('x')),
    identical(Tag('x'), Tag('x')),
    identical(const Tag('x'), Tag('x')),
    Tag('x') == Tag('x'),
    identical(const [1, 2], const [1, 2]),
    identical(const <int>[], const <num>[]),
    identical([1, 2], [1, 2]),
    identical('ab', 'a' 'b'),
    identical('ab', '${s}b'),
    '${s}b' == 'ab',
    identical(const Duration(), Duration.zero),
    identical(const Duration(seconds: 60), const Duration(minutes: 1)),
  ];
}

/// Exercise 1: the list [scenarioIdentical] returns.
List<bool> predictIdentical() {
  throw UnimplementedError('lesson 21, exercise 1');
}
