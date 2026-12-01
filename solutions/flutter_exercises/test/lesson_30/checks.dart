import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// Exercise 4. Checks that [app] behaves as `TodoInput` promises in its doc comment.
///
/// Completes normally for a correct widget and throws a `TestFailure` (a failed `expect`) for a
/// widget that breaks any promise. [app] is a complete app: pump it as it is.
Future<void> checkTodoInput(WidgetTester tester, Widget app) async {
  await tester.pumpWidget(app);
  final field = find.byType(TextField);
  final add = find.widgetWithText(TextButton, 'Add');
  String fieldText() => tester.widget<TextField>(field).controller!.text;

  await tester.enterText(field, 'milk');
  await tester.tap(add);
  await tester.pump();
  expect(find.text('milk'), findsOneWidget, reason: 'Add shows the item');
  expect(fieldText(), isEmpty, reason: 'Add clears the field');

  await tester.enterText(field, '  eggs  ');
  await tester.testTextInput.receiveAction(TextInputAction.done);
  await tester.pump();
  expect(find.text('eggs'), findsOneWidget, reason: 'Enter adds the trimmed item');
  expect(fieldText(), isEmpty, reason: 'Enter clears the field');

  await tester.enterText(field, '   ');
  await tester.tap(add);
  await tester.pump();
  final items = tester
      .widgetList<Text>(
        find.descendant(of: find.byType(Column), matching: find.byType(Text)),
      )
      .map((t) => t.data)
      .where((d) => d != 'Add')
      .toList();
  expect(items, ['milk', 'eggs'], reason: 'blank text adds nothing; the oldest item comes first');
}
