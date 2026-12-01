import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_course/lesson_27/choice_list.dart';
import 'package:flutter_course/lesson_27/editor_commands.dart';
import 'package:flutter_course/lesson_27/predictions.dart';
import 'package:flutter_course/lesson_27/tag_input.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _app(Widget child) => MaterialApp(home: Scaffold(body: child));

Future<void> _pressCtrl(WidgetTester tester, LogicalKeyboardKey key, {bool shift = false}) async {
  await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
  if (shift) await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
  await tester.sendKeyEvent(key);
  if (shift) await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
  await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
  await tester.pump();
}

void main() {
  group('exercise 1: predictions', () {
    for (final behavior in HitTestBehavior.values) {
      testWidgets('corner tap with $behavior', (tester) async {
        var fired = false;
        await tester.pumpWidget(
          Align(
            alignment: Alignment.topLeft,
            child: GestureDetector(
              behavior: behavior,
              onTap: () => fired = true,
              child: const SizedBox(
                width: 100,
                height: 100,
                child: Center(
                  child: SizedBox(width: 10, height: 10, child: ColoredBox(color: Color(0xFF000000))),
                ),
              ),
            ),
          ),
        );
        await tester.tapAt(const Offset(5, 5));
        expect(cornerTapFires(behavior), fired, reason: 'onTap fired: $fired');
      });
    }

    testWidgets('two translucent GestureDetectors in a Stack', (tester) async {
      final log = <String>[];
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: Stack(
            children: [
              for (final name in ['bottom', 'top'])
                Positioned.fill(
                  child: GestureDetector(
                    behavior: HitTestBehavior.translucent,
                    onTap: () => log.add(name),
                  ),
                ),
            ],
          ),
        ),
      );
      await tester.tapAt(const Offset(400, 300));
      expect(stackedDetectorsLog(), log, reason: 'the real log is $log');
    });

    testWidgets('two translucent Listeners in a Stack', (tester) async {
      final log = <String>[];
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: Stack(
            children: [
              for (final name in ['bottom', 'top'])
                Positioned.fill(
                  child: Listener(
                    behavior: HitTestBehavior.translucent,
                    onPointerDown: (_) => log.add(name),
                  ),
                ),
            ],
          ),
        ),
      );
      await tester.tapAt(const Offset(400, 300));
      expect(stackedListenersLog(), log, reason: 'the real log is $log');
    });

    testWidgets('key events bubble up the focus chain', (tester) async {
      final log = <String>[];
      FocusOnKeyEventCallback logAs(String name, KeyEventResult result) => (node, event) {
        if (event is KeyDownEvent) log.add(name);
        return result;
      };
      await tester.pumpWidget(
        Focus(
          onKeyEvent: logAs('outer', KeyEventResult.handled),
          child: Focus(
            onKeyEvent: logAs('middle', KeyEventResult.handled),
            child: Focus(
              autofocus: true,
              onKeyEvent: logAs('inner', KeyEventResult.ignored),
              child: const SizedBox(),
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.keyA);
      expect(keyEventLog(), log, reason: 'the real log is $log');
    });
  });

  group('exercise 2: TagInput', () {
    late List<List<String>> changes;

    Future<void> pumpInput(WidgetTester tester, {List<String> initial = const []}) async {
      changes = [];
      await tester.pumpWidget(_app(TagInput(initialTags: initial, onChanged: changes.add)));
    }

    Future<void> submit(WidgetTester tester, String text) async {
      await tester.enterText(find.byType(TextField), text);
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pump();
    }

    String fieldText(WidgetTester tester) =>
        tester.widget<TextField>(find.byType(TextField)).controller!.text;

    bool fieldHasFocus(WidgetTester tester) =>
        tester.widget<EditableText>(find.byType(EditableText)).focusNode.hasPrimaryFocus;

    testWidgets('shows the initial tags', (tester) async {
      await pumpInput(tester, initial: ['dart', 'flutter']);
      expect(find.text('dart'), findsOneWidget);
      expect(find.text('flutter'), findsOneWidget);
    });

    testWidgets('submitting adds a trimmed tag, clears the field and keeps the focus', (
      tester,
    ) async {
      await pumpInput(tester);
      await submit(tester, '  dart  ');
      expect(find.text('dart'), findsOneWidget, reason: 'the tag "dart" should be shown');
      expect(fieldText(tester), '', reason: 'the field should be cleared after submit');
      expect(changes, [
        ['dart'],
      ]);
      expect(fieldHasFocus(tester), isTrue, reason: 'the field should keep the focus');
      await submit(tester, 'riverpod');
      expect(changes.last, ['dart', 'riverpod']);
    });

    testWidgets('empty and duplicate text adds nothing but clears the field', (tester) async {
      await pumpInput(tester, initial: ['dart']);
      await submit(tester, '   ');
      await submit(tester, 'dart');
      expect(find.text('dart'), findsOneWidget);
      expect(fieldText(tester), '');
      expect(changes, isEmpty, reason: 'onChanged must not run when nothing changed');
    });

    testWidgets('Backspace in an empty field removes the last tag', (tester) async {
      await pumpInput(tester, initial: ['a', 'b']);
      await tester.tap(find.byType(TextField));
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
      await tester.pump();
      expect(find.text('b'), findsNothing, reason: 'Backspace in an empty field removes "b"');
      expect(find.text('a'), findsOneWidget);
      expect(changes, [
        ['a'],
      ]);
    });

    testWidgets('Backspace in a non-empty field edits the text, not the tags', (tester) async {
      await pumpInput(tester, initial: ['a']);
      await tester.enterText(find.byType(TextField), 'xy');
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
      await tester.pump();
      expect(find.text('a'), findsOneWidget);
      expect(changes, isEmpty);
    });

    testWidgets('tapping a tag removes it and focuses the field', (tester) async {
      await pumpInput(tester, initial: ['a', 'b', 'c']);
      await tester.tap(find.text('b'));
      await tester.pump();
      expect(find.text('b'), findsNothing);
      expect(changes, [
        ['a', 'c'],
      ]);
      expect(fieldHasFocus(tester), isTrue, reason: 'the field should take the focus');
    });

    testWidgets('initialTags is read once', (tester) async {
      await pumpInput(tester, initial: ['a']);
      await submit(tester, 'b');
      await tester.pumpWidget(_app(TagInput(initialTags: const ['z'], onChanged: changes.add)));
      expect(find.text('b'), findsOneWidget, reason: 'a rebuild must not reset the tags');
      expect(find.text('z'), findsNothing);
    });
  });

  group('exercise 3: CommandScope', () {
    test('every command has its default keys', () {
      bool isCtrl(EditorCommand c, LogicalKeyboardKey key) {
        final a = c.defaultActivator;
        return a is SingleActivator && a.control && !a.shift && a.trigger == key;
      }

      expect(isCtrl(EditorCommand.save, LogicalKeyboardKey.keyS), isTrue);
      expect(isCtrl(EditorCommand.find, LogicalKeyboardKey.keyF), isTrue);
      expect(isCtrl(EditorCommand.closeTab, LogicalKeyboardKey.keyW), isTrue);
    });

    Future<List<Object>> pumpScope(
      WidgetTester tester, {
      Map<EditorCommand, ShortcutActivator> keymap = const {},
      bool Function(EditorCommand)? isEnabled,
    }) async {
      final log = <Object>[];
      await tester.pumpWidget(
        _app(
          Focus(
            onKeyEvent: (node, event) {
              if (event is KeyDownEvent && event.logicalKey != LogicalKeyboardKey.controlLeft) {
                log.add('outer:${event.logicalKey.keyLabel}');
              }
              return KeyEventResult.ignored;
            },
            child: CommandScope(
              keymap: keymap,
              isEnabled: isEnabled ?? (_) => true,
              onCommand: log.add,
              child: Builder(
                builder: (context) => Focus(
                  autofocus: true,
                  child: GestureDetector(
                    onTap: () => Actions.invoke(context, const CommandIntent(EditorCommand.find)),
                    child: const Text('find'),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      return log;
    }

    testWidgets('default keys run their commands', (tester) async {
      final log = await pumpScope(tester);
      await _pressCtrl(tester, LogicalKeyboardKey.keyS);
      await _pressCtrl(tester, LogicalKeyboardKey.keyW);
      expect(log, [EditorCommand.save, EditorCommand.closeTab]);
    });

    testWidgets('a handled shortcut does not reach the widgets above', (tester) async {
      final log = await pumpScope(tester);
      await _pressCtrl(tester, LogicalKeyboardKey.keyS);
      expect(log.whereType<String>(), isEmpty, reason: 'Ctrl+S should be handled: $log');
    });

    testWidgets('the keymap replaces a default', (tester) async {
      final log = await pumpScope(
        tester,
        keymap: {
          EditorCommand.save: const SingleActivator(
            LogicalKeyboardKey.keyS,
            control: true,
            shift: true,
          ),
        },
      );
      await _pressCtrl(tester, LogicalKeyboardKey.keyS);
      expect(log.whereType<EditorCommand>(), isEmpty, reason: 'Ctrl+S is no longer save');
      await _pressCtrl(tester, LogicalKeyboardKey.keyS, shift: true);
      expect(log.whereType<EditorCommand>(), [EditorCommand.save]);
    });

    testWidgets('a disabled command leaves its key to the widgets above', (tester) async {
      final log = await pumpScope(tester, isEnabled: (c) => c != EditorCommand.save);
      await _pressCtrl(tester, LogicalKeyboardKey.keyS);
      await _pressCtrl(tester, LogicalKeyboardKey.keyF);
      expect(log, ['outer:S', EditorCommand.find]);
    });

    testWidgets('a command can be invoked without keys', (tester) async {
      final log = await pumpScope(tester);
      await tester.tap(find.text('find'));
      expect(log, [EditorCommand.find]);
    });
  });

  group('exercise 4: ChoiceList', () {
    const items = ['alpha', 'beta', 'gamma', 'delta'];

    Finder highlighted(String item) =>
        find.descendant(of: find.byKey(const ValueKey('highlighted')), matching: find.text(item));

    Future<(List<String>, List<String>)> pumpList(WidgetTester tester) async {
      final selected = <String>[];
      final outer = <String>[];
      await tester.pumpWidget(
        _app(
          Focus(
            onKeyEvent: (node, event) {
              if (event is KeyDownEvent) outer.add(event.logicalKey.keyLabel);
              return KeyEventResult.ignored;
            },
            child: Column(
              children: [
                ChoiceList(items: items, onSelected: selected.add, autofocus: true),
                const TextField(),
              ],
            ),
          ),
        ),
      );
      await tester.pump();
      return (selected, outer);
    }

    testWidgets('highlights the first item at start', (tester) async {
      await pumpList(tester);
      expect(highlighted('alpha'), findsOneWidget);
      expect(find.byKey(const ValueKey('highlighted')), findsOneWidget);
    });

    testWidgets('arrows move the highlight and stop at the ends', (tester) async {
      await pumpList(tester);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
      await tester.pump();
      expect(highlighted('alpha'), findsOneWidget, reason: 'Up on the first item stays there');
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pump();
      expect(highlighted('beta'), findsOneWidget);
      for (var i = 0; i < 5; i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      }
      await tester.pump();
      expect(highlighted('delta'), findsOneWidget, reason: 'Down stops at the last item');
    });

    testWidgets('a held key keeps moving the highlight', (tester) async {
      await pumpList(tester);
      await tester.sendKeyDownEvent(LogicalKeyboardKey.arrowDown);
      await tester.sendKeyRepeatEvent(LogicalKeyboardKey.arrowDown);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.arrowDown);
      await tester.pump();
      expect(highlighted('gamma'), findsOneWidget, reason: 'a down and a repeat: two steps');
    });

    testWidgets('Home and End jump to the ends', (tester) async {
      await pumpList(tester);
      await tester.sendKeyEvent(LogicalKeyboardKey.end);
      await tester.pump();
      expect(highlighted('delta'), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.home);
      await tester.pump();
      expect(highlighted('alpha'), findsOneWidget);
    });

    testWidgets('Enter selects the highlighted item', (tester) async {
      final (selected, _) = await pumpList(tester);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      expect(selected, ['beta']);
    });

    testWidgets('other keys go up the focus chain', (tester) async {
      final (_, outer) = await pumpList(tester);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyX);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      expect(outer, ['X'], reason: 'the list handles arrows itself and leaves X to its parents');
    });

    testWidgets('Tab moves the focus to the next field', (tester) async {
      await pumpList(tester);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      final field = tester.widget<EditableText>(find.byType(EditableText));
      expect(field.focusNode.hasPrimaryFocus, isTrue, reason: 'Tab should focus the TextField');
    });

    testWidgets('tapping an item highlights, focuses and selects it', (tester) async {
      final (selected, _) = await pumpList(tester);
      await tester.tap(find.byType(TextField));
      await tester.pump();
      await tester.tap(find.text('gamma'));
      await tester.pump();
      expect(selected, ['gamma']);
      expect(highlighted('gamma'), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pump();
      expect(highlighted('delta'), findsOneWidget, reason: 'the list should have the focus');
    });
  });
}
