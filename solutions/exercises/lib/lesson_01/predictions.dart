// Exercise 2: replace each `throw` with your prediction, then run the tests.
// Predict first, check with real commands afterwards.

/// Does `dart run app.dart` (no flags) evaluate `assert` statements?
bool get assertsInDartRun => false;

/// Does `dart test` evaluate `assert` statements?
bool get assertsInDartTest => true;

/// The exit code of `dart run app.dart` when `app.dart` is `int main() => 3;`.
// The value main returns is ignored; only `exitCode` or `exit()` set the code.
int get exitCodeOfIntMain => 0;

/// The list `main` receives for `dart run bin/app.dart -v "a b" c`.
// The shell removes the quotes; `dart run` and the script path are not part of the list.
List<String> get argsOfMain => ['-v', 'a b', 'c'];

/// What `print(9007199254740992 + 1);` prints after `dart compile js`, run in a browser
/// or Node.js.
// On the web an int is a JavaScript number: 2^53 + 1 is not representable.
String get printedOnWeb => '9007199254740992';

/// The exit code of `dart analyze` when it finds only `info` diagnostics and is run without
/// `--fatal-infos`.
int get analyzeExitCodeWithOnlyInfos => 0;
