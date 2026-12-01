import 'package:flutter_riverpod/flutter_riverpod.dart';

/// An immutable to-do item.
class Todo {
  const Todo({required this.id, required this.title, this.done = false});

  final int id;
  final String title;
  final bool done;

  /// Exercise 2. A copy with the given fields replaced.
  Todo copyWith({String? title, bool? done}) =>
      throw UnimplementedError('lesson 26, exercise 2');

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
  @override
  List<Todo> build() => throw UnimplementedError('lesson 26, exercise 2');

  /// Appends a new item; ids start at 1 and grow by one per added item.
  void add(String title) => throw UnimplementedError('lesson 26, exercise 2');

  /// Flips `done` of the item with [id]; an unknown id leaves [state]
  /// as it is (the same list).
  void toggle(int id) => throw UnimplementedError('lesson 26, exercise 2');

  /// Removes the item with [id]; an unknown id leaves [state]
  /// as it is (the same list).
  void remove(int id) => throw UnimplementedError('lesson 26, exercise 2');
}

final todosProvider = NotifierProvider<TodosNotifier, List<Todo>>(
  TodosNotifier.new,
);

/// Exercise 2. How many items are not done.
final remainingCountProvider = Provider<int>(
  (ref) => throw UnimplementedError('lesson 26, exercise 2'),
);

/// Which items a list shows.
enum TodoFilter { all, active, done }

/// Exercise 2. The current filter, [TodoFilter.all] at first.
class TodoFilterNotifier extends Notifier<TodoFilter> {
  @override
  TodoFilter build() => throw UnimplementedError('lesson 26, exercise 2');

  void set(TodoFilter filter) =>
      throw UnimplementedError('lesson 26, exercise 2');
}

final todoFilterProvider = NotifierProvider<TodoFilterNotifier, TodoFilter>(
  TodoFilterNotifier.new,
);

/// Exercise 2. The items the current filter lets through, in order.
final visibleTodosProvider = Provider<List<Todo>>(
  (ref) => throw UnimplementedError('lesson 26, exercise 2'),
);
