// Exercise 5: immutable state updated by replacing, with structural sharing.

/// One todo item, immutable, compared by value.
final class Todo {
  const Todo({required this.id, required this.title, this.done = false});

  final int id;
  final String title;
  final bool done;

  /// A copy with the given fields replaced.
  Todo copyWith({String? title, bool? done}) =>
      Todo(id: id, title: title ?? this.title, done: done ?? this.done);

  @override
  bool operator ==(Object other) =>
      other is Todo &&
      other.id == id &&
      other.title == title &&
      other.done == done;

  @override
  int get hashCode => Object.hash(id, title, done);

  @override
  String toString() => 'Todo($id, $title${done ? ', done' : ''})';
}

/// The whole todo list state, immutable, compared by value.
///
/// [todos] is unmodifiable. Two states are equal when their todo lists are
/// equal element by element.
final class TodoState {
  TodoState(Iterable<Todo> todos) : todos = List.unmodifiable(todos);

  final List<Todo> todos;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! TodoState || other.todos.length != todos.length) {
      return false;
    }
    for (var i = 0; i < todos.length; i++) {
      if (other.todos[i] != todos[i]) return false;
    }
    return true;
  }

  @override
  int get hashCode => Object.hashAll(todos);

  @override
  String toString() => 'TodoState($todos)';
}

/// [state] with a new todo titled [title] at the end, not done, with an id
/// one greater than the largest id (1 for an empty list).
///
/// The existing [Todo] objects are reused, not copied.
TodoState addTodo(TodoState state, String title) {
  final maxId = state.todos.fold(0, (max, t) => t.id > max ? t.id : max);
  return TodoState([...state.todos, Todo(id: maxId + 1, title: title)]);
}

/// [state] with the todo [id] flipped between done and not done.
///
/// Only that todo is replaced; the others are the same objects. When no todo
/// has [id], returns [state] itself.
TodoState toggleTodo(TodoState state, int id) {
  if (!state.todos.any((t) => t.id == id)) return state;
  return TodoState([
    for (final t in state.todos) t.id == id ? t.copyWith(done: !t.done) : t,
  ]);
}

/// [state] without the done todos. When none is done, returns [state]
/// itself.
TodoState clearDone(TodoState state) {
  if (!state.todos.any((t) => t.done)) return state;
  return TodoState(state.todos.where((t) => !t.done));
}
