// Exercise 5: design a sealed command type and run a script with it.

/// The state after a script: the position and what was said.
typedef RobotState = ({int x, int y, List<String> log});

/// Runs a robot script, one command per line, starting at (0, 0):
///
/// - `move <dx> <dy>`: moves by two integers, such as `move 2 -1`;
/// - `say <words...>`: appends `'(x, y): words'` to the log, with the current
///   position and the words joined by single spaces; `say` alone says `''`;
/// - `undo`: reverts the last `move` not yet undone; with none, does nothing;
/// - `quit`: stops; later lines are not read, even malformed ones.
///
/// Words are separated by any whitespace; blank lines are skipped. Any other
/// line, or a `move` without exactly two integers, throws a
/// [FormatException] whose message contains the 1-based line number.
///
/// Design it yourself: parse each line into a value of a sealed `Command`
/// hierarchy with a list pattern, then apply commands with an exhaustive
/// switch. The test checks only [runScript].
RobotState runScript(List<String> lines) =>
    throw UnimplementedError('lesson 14, exercise 5');
