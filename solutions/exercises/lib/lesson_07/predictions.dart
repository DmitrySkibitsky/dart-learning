// Exercise 1: replace each `throw` with your prediction, then run the tests.
// The code the questions are about is below; do not change it.

/// Is a [StateError] an [Exception]?
// StateError is an Error: a bug in the program, not a condition to handle.
bool get stateErrorIsException => false;

/// Is a [FormatException] an [Error]?
// Malformed input is expected: FormatException is an Exception.
bool get formatExceptionIsError => false;

/// The value [finallyWins] returns.
// A return in finally replaces the exception in flight; the StateError is lost.
int get finallyWinsResult => -1;

/// The lines [flow] prints, in order.
// `on StateError` does not match; inner finally runs, the rest of inner and the line
// after it are skipped, and `on Exception` catches the FormatException.
List<String> get flowLines => [
  'inner try',
  'inner finally',
  'outer caught FormatException',
  'outer finally',
];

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
