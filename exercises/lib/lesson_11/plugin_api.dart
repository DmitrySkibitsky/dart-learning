// Given code for exercise 3: a library you use but do not own. Do not change this file; write
// your code in plugins.dart and let the compiler tell you what this library allows.

/// Keeps the names of all plugins created with it. Final: nobody outside this library can
/// extend or fake it.
final class Registry {
  final List<String> _names = [];

  List<String> get names => List.unmodifiable(_names);

  void _register(Plugin plugin) => _names.add(plugin.name);
}

/// A plugin registers itself when it is created.
///
/// Base: outside this library it can be extended but not implemented, so every plugin
/// object has gone through this constructor and is in a registry.
abstract base class Plugin {
  final String name;

  Plugin(this.name, Registry registry) {
    registry._register(this);
  }

  /// What the plugin answers to [event].
  String handle(Event event);
}

/// The time source plugins use. Interface: outside this library it can be implemented
/// (a fake clock for tests) but not extended.
interface class Clock {
  DateTime now() => DateTime.now();
}

/// What a plugin receives. Sealed: these three cases are all there is, so a `switch` over
/// an [Event] in any library can be exhaustive.
sealed class Event {
  const Event();
}

final class Started extends Event {
  final DateTime at;
  const Started(this.at);
}

final class Message extends Event {
  final String text;
  const Message(this.text);
}

final class Stopped extends Event {
  const Stopped();
}
