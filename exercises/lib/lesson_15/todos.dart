// Exercise 5: immutable state updated by replacing, with structural sharing.

/// One todo item, immutable, compared by value.
final class Todo {
  const Todo({required this.id, required this.title, this.done = false});

  final int id;
  final String title;
  final bool done;

  /// A copy with the given fields replaced.
  Todo copyWith({String? title, bool? done}) =>
      throw UnimplementedError('lesson 15, exercise 5');

  @override
  String toString() => 'Todo($id, $title${done ? ', done' : ''})';
}

/// The whole todo list state, immutable, compared by value.
///
/// [todos] is unmodifiable. Two states are equal when their todo lists are
/// equal element by element.
final class TodoState {
  TodoState(Iterable<Todo> todos) : todos = const [] {
    throw UnimplementedError('lesson 15, exercise 5');
  }

  final List<Todo> todos;
}

/// [state] with a new todo titled [title] at the end, not done, with an id
/// one greater than the largest id (1 for an empty list).
///
/// The existing [Todo] objects are reused, not copied.
TodoState addTodo(TodoState state, String title) =>
    throw UnimplementedError('lesson 15, exercise 5');

/// [state] with the todo [id] flipped between done and not done.
///
/// Only that todo is replaced; the others are the same objects. When no todo
/// has [id], returns [state] itself.
TodoState toggleTodo(TodoState state, int id) =>
    throw UnimplementedError('lesson 15, exercise 5');

/// [state] without the done todos. When none is done, returns [state]
/// itself.
TodoState clearDone(TodoState state) =>
    throw UnimplementedError('lesson 15, exercise 5');
