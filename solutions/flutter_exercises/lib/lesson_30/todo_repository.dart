import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Where the todo list is stored. Given code: do not change it.
abstract interface class TodoRepository {
  Future<List<String>> load();

  Future<void> add(String title);
}

/// Given code: the app provides a real repository by overriding this.
final todoRepositoryProvider = Provider<TodoRepository>(
  (ref) => throw UnimplementedError('override todoRepositoryProvider'),
);

/// Given code.
final todosProvider = FutureProvider<List<String>>(
  (ref) => ref.watch(todoRepositoryProvider).load(),
  retry: (retryCount, error) => null,
);

/// Given code: the page the tests drive with your fake.
class TodoListPage extends ConsumerWidget {
  const TodoListPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Column(
      children: [
        TextButton(
          onPressed: () async {
            await ref.read(todoRepositoryProvider).add('New task');
            ref.invalidate(todosProvider);
          },
          child: const Text('Add'),
        ),
        ...switch (ref.watch(todosProvider)) {
          AsyncValue(:final value?) => [for (final todo in value) Text(todo)],
          AsyncError(:final error) => [Text('Error: $error')],
          AsyncLoading() => [const Text('loading')],
        },
      ],
    );
  }
}

/// Exercise 3. An in-memory [TodoRepository] for tests.
///
/// - Starts with [initial] (copied, so the caller's list is not changed).
/// - [load] returns a copy of the current list after [latency] (by default at once, in the next
///   microtask); [loadCalls] counts its calls.
/// - [add] appends the title after [latency]; [added] lists every added title in order.
/// - When [failNextLoad] is set, the next [load] throws it (after [latency]) and resets it to
///   null; the loads after that succeed again.
class FakeTodoRepository implements TodoRepository {
  FakeTodoRepository([List<String> initial = const []]) : _todos = [...initial];

  final List<String> _todos;
  final added = <String>[];
  var loadCalls = 0;
  Duration latency = Duration.zero;
  Object? failNextLoad;

  @override
  Future<List<String>> load() async {
    loadCalls++;
    await Future<void>.delayed(latency);
    final error = failNextLoad;
    if (error != null) {
      failNextLoad = null;
      throw error;
    }
    return [..._todos];
  }

  @override
  Future<void> add(String title) async {
    await Future<void>.delayed(latency);
    _todos.add(title);
    added.add(title);
  }
}
