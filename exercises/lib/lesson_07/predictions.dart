// Exercise 1: replace each `throw` with your prediction, then run the tests.
// The code the questions are about is below; do not change it.

/// Is a [StateError] an [Exception]?
bool get stateErrorIsException =>
    throw UnimplementedError('lesson 07, exercise 1');

/// Is a [FormatException] an [Error]?
bool get formatExceptionIsError =>
    throw UnimplementedError('lesson 07, exercise 1');

/// The value [finallyWins] returns.
int get finallyWinsResult => throw UnimplementedError('lesson 07, exercise 1');

/// The lines [flow] prints, in order.
List<String> get flowLines => throw UnimplementedError('lesson 07, exercise 1');

int finallyWins() {
  try {
    throw StateError('lost');
  } finally {
    // ignore: control_flow_in_finally
    return -1;
  }
}

void flow(void Function(String) print) {
  void inner() {
    try {
      print('inner try');
      throw FormatException('bad');
    } on StateError {
      print('inner StateError');
    } finally {
      print('inner finally');
    }
    print('inner end');
  }

  try {
    inner();
    print('after inner');
  } on Exception catch (e) {
    print('outer caught ${e.runtimeType}');
  } finally {
    print('outer finally');
  }
}
