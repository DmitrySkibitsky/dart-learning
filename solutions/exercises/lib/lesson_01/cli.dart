import 'greeting.dart';

/// The usage line [runCli] prints.
const usage = 'usage: greet [--shout] [--help] [--] <name>...';

/// Exit code for a command line the program does not understand (BSD `EX_USAGE`).
const exitUsage = 64;

/// Exercise 3: the whole program behind a thin `main`.
///
/// `main` would be `exitCode = runCli(args, stdout, stderr);`; this function never touches
/// `dart:io`, so a test can call it with [StringBuffer]s.
///
/// - `--help` anywhere (before `--`): write [usage] to [out], return 0.
/// - an argument that starts with `-` and is not `--shout`, `--help` or `--`: write
///   `unknown option: <arg>` and then [usage] to [err], return [exitUsage].
/// - `--` ends the options: every argument after it is a name, even `-x`.
/// - no names: write [usage] to [err], return [exitUsage].
/// - otherwise write [greeting] of the names to [out] (upper-cased with `--shout`) and
///   return 0.
///
/// Every message is one line (`writeln`).
int runCli(List<String> args, StringSink out, StringSink err) {
  var shout = false;
  var optionsEnded = false;
  final names = <String>[];
  for (final arg in args) {
    if (optionsEnded || !arg.startsWith('-')) {
      names.add(arg);
    } else if (arg == '--') {
      optionsEnded = true;
    } else if (arg == '--help') {
      out.writeln(usage);
      return 0;
    } else if (arg == '--shout') {
      shout = true;
    } else {
      err.writeln('unknown option: $arg');
      err.writeln(usage);
      return exitUsage;
    }
  }
  if (names.isEmpty) {
    err.writeln(usage);
    return exitUsage;
  }
  final text = greeting(names);
  out.writeln(shout ? text.toUpperCase() : text);
  return 0;
}
