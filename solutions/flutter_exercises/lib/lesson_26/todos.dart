import 'package:flutter_riverpod/flutter_riverpod.dart';

/// An immutable to-do item.
class Todo {
  const Todo({required this.id, required this.title, this.done = false});

  final int id;
  final String title;
  final bool done;

  /// Exercise 2. A copy with the given fields replaced.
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

/// Exercise 2. The to-do list. Starts empty. Every change replaces [state]
/// with a new list; lists and items already handed out never change.
class TodosNotifier extends Notifier<List<Todo>> {
  var _nextId = 1;

  @override
  List<Todo> build() => const [];

  /// Appends a new item; ids start at 1 and grow by one per added item.
  void add(String title) {
    state = [...state, Todo(id: _nextId++, title: title)];
  }

  bool _has(int id) => state.any((todo) => todo.id == id);

  /// Flips `done` of the item with [id]; an unknown id leaves [state]
  /// as it is (the same list).
  void toggle(int id) {
    if (!_has(id)) return;
    state = [
      for (final todo in state)
        if (todo.id == id) todo.copyWith(done: !todo.done) else todo,
    ];
  }

  /// Removes the item with [id]; an unknown id leaves [state]
  /// as it is (the same list).
  void remove(int id) {
    if (!_has(id)) return;
    state = [
      for (final todo in state)
        if (todo.id != id) todo,
    ];
  }
}

final todosProvider = NotifierProvider<TodosNotifier, List<Todo>>(
  TodosNotifier.new,
);

/// Exercise 2. How many items are not done.
final remainingCountProvider = Provider<int>((ref) {
  return ref.watch(todosProvider).where((todo) => !todo.done).length;
});

/// Which items a list shows.
enum TodoFilter { all, active, done }

/// Exercise 2. The current filter, [TodoFilter.all] at first.
class TodoFilterNotifier extends Notifier<TodoFilter> {
  @override
  TodoFilter build() => TodoFilter.all;

  void set(TodoFilter filter) => state = filter;
}

final todoFilterProvider = NotifierProvider<TodoFilterNotifier, TodoFilter>(
  TodoFilterNotifier.new,
);

/// Exercise 2. The items the current filter lets through, in order.
final visibleTodosProvider = Provider<List<Todo>>((ref) {
  final todos = ref.watch(todosProvider);
  return switch (ref.watch(todoFilterProvider)) {
    TodoFilter.all => todos,
    TodoFilter.active => [
      for (final t in todos)
        if (!t.done) t,
    ],
    TodoFilter.done => [
      for (final t in todos)
        if (t.done) t,
    ],
  };
});
