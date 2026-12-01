// Exercise 5: design a sealed command type and run a script with it.

/// The state after a script: the position and what was said.
typedef RobotState = ({int x, int y, List<String> log});

sealed class Command {}

final class Move extends Command {
  Move(this.dx, this.dy);
  final int dx, dy;
}

final class Say extends Command {
  Say(this.text);
  final String text;
}

final class Undo extends Command {}

final class Quit extends Command {}

Command _parse(String line, int lineNumber) =>
    switch (line.trim().split(RegExp(r'\s+'))) {
      ['move', final dx, final dy] => switch ((
        int.tryParse(dx),
        int.tryParse(dy),
      )) {
        (final x?, final y?) => Move(x, y),
        _ => throw FormatException('Line $lineNumber: move needs two integers'),
      },
      ['say', ...final words] => Say(words.join(' ')),
      ['undo'] => Undo(),
      ['quit'] => Quit(),
      _ => throw FormatException('Line $lineNumber: unknown command "$line"'),
    };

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
RobotState runScript(List<String> lines) {
  var x = 0, y = 0;
  final log = <String>[];
  final moves = <Move>[];
  for (final (i, line) in lines.indexed) {
    if (line.trim().isEmpty) continue;
    switch (_parse(line, i + 1)) {
      case Move(:final dx, :final dy) && final move:
        x += dx;
        y += dy;
        moves.add(move);
      case Say(:final text):
        log.add('($x, $y): $text');
      case Undo():
        if (moves.isNotEmpty) {
          final Move(:dx, :dy) = moves.removeLast();
          x -= dx;
          y -= dy;
        }
      case Quit():
        return (x: x, y: y, log: log);
    }
  }
  return (x: x, y: y, log: log);
}
