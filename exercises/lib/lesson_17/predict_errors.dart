/// The scenario of exercise 1. Do not change it: predict what it logs.
Future<List<String>> scenarioErrors() async {
  final log = <String>[];

  Future<int> fail(String label) async {
    log.add('$label throws');
    throw StateError(label);
  }

  // Story a: then, catchError, then.
  await fail('a')
      .then((v) {
        log.add('a then');
        return v;
      })
      .catchError((Object e) {
        log.add('a catchError');
        return 0;
      })
      .then((v) => log.add('a then after catchError: $v'));

  // Story b: whenComplete inside try.
  try {
    await fail('b').whenComplete(() => log.add('b whenComplete'));
    log.add('b after await');
  } on StateError {
    log.add('b caught');
  } finally {
    log.add('b finally');
  }

  // Story c: catchError with a test that does not match.
  try {
    await fail('c').catchError((Object e) {
      log.add('c catchError');
      return 0;
    }, test: (e) => e is FormatException);
  } on StateError {
    log.add('c caught by try');
  }

  // Story d: return without await inside try.
  Future<int> noAwait() async {
    try {
      // ignore: unawaited_return_in_try_block, the mistake this story shows
      return fail('d');
    } on StateError {
      log.add('d inner catch');
      return -1;
    }
  }

  try {
    await noAwait();
  } on StateError {
    log.add('d outer catch');
  }

  // Story e: then with onError.
  final e = await fail('e').then(
    (v) => v,
    onError: (Object error) {
      log.add('e onError');
      return 5;
    },
  );
  log.add('e result: $e');

  return log;
}

/// Exercise 1: every label [scenarioErrors] logs, in the order you expect.
List<String> predictErrors() {
  throw UnimplementedError('lesson 17, exercise 1');
}
