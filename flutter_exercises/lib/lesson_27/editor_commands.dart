import 'package:flutter/widgets.dart';

/// Exercise 3. The commands of a small editor.
///
/// Each value carries its default key combination in [defaultActivator]:
/// `save` is Ctrl+S, `find` is Ctrl+F, `closeTab` is Ctrl+W. Declare it once, with the value
/// (an enhanced enum), not in a map or a `switch` elsewhere.
enum EditorCommand {
  save,
  find,
  closeTab;

  ShortcutActivator get defaultActivator => throw UnimplementedError('lesson 27, exercise 3');
}

/// The intent of running one [EditorCommand], whatever key or button asked for it.
class CommandIntent extends Intent {
  const CommandIntent(this.command);

  final EditorCommand command;
}

/// Exercise 3. Binds keys to [EditorCommand]s for its subtree.
///
/// - A command's keys are its entry in [keymap], or its [EditorCommand.defaultActivator] when
///   [keymap] has none.
/// - When a command's keys are pressed while the focus is inside [child], [onCommand] runs with
///   that command, and the key event is handled.
/// - A command for which [isEnabled] returns false does nothing, and its key event goes on up
///   the focus chain as if no shortcut matched.
/// - Code inside [child] can run a command without a key:
///   `Actions.invoke(context, const CommandIntent(EditorCommand.find))`.
class CommandScope extends StatelessWidget {
  const CommandScope({
    super.key,
    this.keymap = const {},
    this.isEnabled = _always,
    required this.onCommand,
    required this.child,
  });

  final Map<EditorCommand, ShortcutActivator> keymap;
  final bool Function(EditorCommand command) isEnabled;
  final ValueChanged<EditorCommand> onCommand;
  final Widget child;

  static bool _always(EditorCommand command) => true;

  @override
  Widget build(BuildContext context) => throw UnimplementedError('lesson 27, exercise 3');
}
