// Exercise 2: replace each `throw` with your prediction, then run the tests.
// Predict first, check with real commands afterwards.

/// Does `dart run app.dart` (no flags) evaluate `assert` statements?
bool get assertsInDartRun => throw UnimplementedError('lesson 01, exercise 2');

/// Does `dart test` evaluate `assert` statements?
bool get assertsInDartTest => throw UnimplementedError('lesson 01, exercise 2');

/// The exit code of `dart run app.dart` when `app.dart` is `int main() => 3;`.
int get exitCodeOfIntMain => throw UnimplementedError('lesson 01, exercise 2');

/// The list `main` receives for `dart run bin/app.dart -v "a b" c`.
List<String> get argsOfMain =>
    throw UnimplementedError('lesson 01, exercise 2');

/// What `print(9007199254740992 + 1);` prints after `dart compile js`, run in a browser
/// or Node.js.
String get printedOnWeb => throw UnimplementedError('lesson 01, exercise 2');

/// The exit code of `dart analyze` when it finds only `info` diagnostics and is run without
/// `--fatal-infos`.
int get analyzeExitCodeWithOnlyInfos =>
    throw UnimplementedError('lesson 01, exercise 2');
