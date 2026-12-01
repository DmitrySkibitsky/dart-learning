import 'package:flutter/widgets.dart';

/// A to-do item. Two items may share a title; [id] is unique.
class Todo {
  const Todo(this.id, this.title);

  final int id;
  final String title;
}

/// Exercise 2. One row of the list: shows `[ ] <title>`, and after a tap
/// `[x] <title>`; another tap clears the mark. Whether the row is done is
/// kept in the row's own [State], not in [Todo].
class TodoRow extends StatefulWidget {
  const TodoRow({super.key, required this.todo});

  final Todo todo;

  @override
  State<TodoRow> createState() => _TodoRowState();
}

class _TodoRowState extends State<TodoRow> {
  bool _done = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => setState(() => _done = !_done),
      child: Text('${_done ? '[x]' : '[ ]'} ${widget.todo.title}'),
    );
  }
}

/// Exercise 2. Shows [todos] as a [Column] of [TodoRow]s, in order. A row's
/// mark must stay with its item when items are removed, inserted or
/// reordered.
class TodoListView extends StatelessWidget {
  const TodoListView({super.key, required this.todos});

  final List<Todo> todos;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (final todo in todos) TodoRow(key: ValueKey(todo.id), todo: todo),
      ],
    );
  }
}
