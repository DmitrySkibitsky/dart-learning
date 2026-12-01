import 'package:material_ui/material_ui.dart';

/// Exercise 5. A list of [count] contacts, `Text('Contact <i>')` for `i` from 0, each row
/// 48 logical pixels high.
///
/// - Builds only the rows near the visible part: [onItemBuild] is called with the index of each
///   row as it is built.
/// - Scrolling with [controller] to `position.maxScrollExtent` shows the last contact at once,
///   without building the rows in between.
class ContactList extends StatelessWidget {
  const ContactList({super.key, required this.count, this.controller, this.onItemBuild});

  final int count;
  final ScrollController? controller;
  final ValueChanged<int>? onItemBuild;

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      controller: controller,
      itemCount: count,
      itemExtent: 48,
      itemBuilder: (context, i) {
        onItemBuild?.call(i);
        return Text('Contact $i');
      },
    );
  }
}
