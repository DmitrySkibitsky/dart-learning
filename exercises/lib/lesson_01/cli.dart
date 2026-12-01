// Uses `greeting` from greeting.dart: import it.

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
  throw UnimplementedError('lesson 01, exercise 3');
}
