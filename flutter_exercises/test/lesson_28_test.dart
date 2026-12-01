import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_course/lesson_28/app_tokens.dart';
import 'package:flutter_course/lesson_28/confirm_delete.dart';
import 'package:flutter_course/lesson_28/info_popup.dart';
import 'package:flutter_course/lesson_28/pick_from_list.dart';
import 'package:flutter_course/lesson_28/predictions.dart';
import 'package:flutter_test/flutter_test.dart';

/// Runs [onPressed] from a button on a page and keeps what it returns.
class _Launcher extends StatelessWidget {
  const _Launcher({required this.onPressed});

  final Future<Object?> Function(BuildContext context) onPressed;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Center(
      child: TextButton(onPressed: () => onPressed(context), child: const Text('open')),
    ),
  );
}

class _Counted extends StatefulWidget {
  const _Counted({required this.states, required this.child});

  final List<State> states;
  final Widget child;

  @override
  State<_Counted> createState() => _CountedState();
}

class _CountedState extends State<_Counted> {
  @override
  void initState() {
    super.initState();
    widget.states.add(this);
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

void main() {
  group('exercise 1: predictions', () {
    testWidgets('what showDialog returns after a barrier tap', (tester) async {
      Object? result = 'not completed';
      await tester.pumpWidget(
        MaterialApp(
          home: _Launcher(
            onPressed: (context) async => result = await showDialog<bool>(
              context: context,
              builder: (context) => AlertDialog(
                actions: [
                  TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Yes')),
                  TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('No')),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();
      expect(barrierTapResult(), result, reason: 'showDialog completed with $result');
    });

    testWidgets('whether the first page keeps its State', (tester) async {
      final states = <State>[];
      await tester.pumpWidget(
        MaterialApp(
          home: _Counted(
            states: states,
            child: _Launcher(
              onPressed: (context) => Navigator.push<int>(
                context,
                MaterialPageRoute(
                  builder: (context) => Scaffold(
                    body: TextButton(
                      onPressed: () => Navigator.pop(context, 42),
                      child: const Text('back'),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('back'));
      await tester.pumpAndSettle();
      final survived = states.length == 1 && states.single.mounted;
      expect(pageStateSurvivesPush(), survived, reason: 'states created: ${states.length}');
    });

    testWidgets('which theme Theme.of sees next to a Theme widget', (tester) async {
      const green = Color(0xFF00AA00);
      const purple = Color(0xFF8800AA);
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(colorScheme: const ColorScheme.light(primary: green)),
          home: Builder(
            builder: (context) => Theme(
              data: ThemeData(colorScheme: const ColorScheme.light(primary: purple)),
              child: Text('x', style: TextStyle(color: Theme.of(context).colorScheme.primary)),
            ),
          ),
        ),
      );
      final color = tester.widget<Text>(find.text('x')).style!.color!;
      final outer = color.toARGB32() == green.toARGB32();
      expect(themeOfSeesOuterTheme(), outer, reason: 'the text is ${outer ? 'green' : 'purple'}');
    });

    testWidgets('which brightness ThemeMode.system picks', (tester) async {
      tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      late Brightness brightness;
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(brightness: Brightness.light),
          darkTheme: ThemeData(brightness: Brightness.dark),
          home: Builder(
            builder: (context) {
              brightness = Theme.of(context).brightness;
              return const SizedBox();
            },
          ),
        ),
      );
      expect(brightnessInSystemDarkMode(), brightness.name);
    });
  });

  group('exercise 2: confirmDelete', () {
    Future<List<bool>> open(WidgetTester tester) async {
      final results = <bool>[];
      await tester.pumpWidget(
        MaterialApp(
          home: _Launcher(
            onPressed: (context) async => results.add(await confirmDelete(context, 'notes.txt')),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      return results;
    }

    testWidgets('shows the name in the title', (tester) async {
      await open(tester);
      expect(find.byType(AlertDialog), findsOneWidget);
      expect(find.text('Delete notes.txt?'), findsOneWidget);
    });

    testWidgets('Delete completes with true and closes the dialog', (tester) async {
      final results = await open(tester);
      await tester.tap(find.widgetWithText(TextButton, 'Delete'));
      await tester.pumpAndSettle();
      expect(results, [true]);
      expect(find.byType(AlertDialog), findsNothing);
    });

    testWidgets('Cancel completes with false', (tester) async {
      final results = await open(tester);
      await tester.tap(find.widgetWithText(TextButton, 'Cancel'));
      await tester.pumpAndSettle();
      expect(results, [false]);
    });

    testWidgets('a barrier tap completes with false, not null', (tester) async {
      final results = await open(tester);
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();
      expect(results, [false]);
    });

    testWidgets('Escape completes with false', (tester) async {
      final results = await open(tester);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(results, [false]);
    });
  });

  group('exercise 3: pickFromList and CityField', () {
    testWidgets('pickFromList returns the tapped item', (tester) async {
      final results = <int?>[];
      await tester.pumpWidget(
        MaterialApp(
          home: _Launcher(
            onPressed: (context) async => results.add(
              await pickFromList<int>(
                context,
                title: 'Numbers',
                items: [1, 2, 3],
                label: (n) => 'n$n',
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      expect(find.widgetWithText(AppBar, 'Numbers'), findsOneWidget);
      expect(find.byType(ListTile), findsNWidgets(3));
      await tester.tap(find.text('n2'));
      await tester.pumpAndSettle();
      expect(results, [2]);
      expect(find.text('open'), findsOneWidget, reason: 'the list page should be closed');
    });

    testWidgets('pickFromList returns null on back', (tester) async {
      final results = <String?>[];
      await tester.pumpWidget(
        MaterialApp(
          home: _Launcher(
            onPressed: (context) async => results.add(
              await pickFromList<String>(context, title: 'T', items: ['a'], label: (s) => s),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(results, [null]);
    });

    testWidgets('CityField shows the picked city and reports it', (tester) async {
      final changes = <String>[];
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CityField(cities: const ['Berlin', 'Lisbon'], onChanged: changes.add),
          ),
        ),
      );
      expect(find.text('City: none'), findsOneWidget);
      await tester.tap(find.text('Choose'));
      await tester.pumpAndSettle();
      expect(find.widgetWithText(AppBar, 'Cities'), findsOneWidget);
      await tester.tap(find.text('Lisbon'));
      await tester.pumpAndSettle();
      expect(find.text('City: Lisbon'), findsOneWidget);
      expect(changes, ['Lisbon']);
    });

    testWidgets('CityField keeps its choice when the user goes back', (tester) async {
      final changes = <String>[];
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CityField(cities: const ['Berlin', 'Lisbon'], onChanged: changes.add),
          ),
        ),
      );
      await tester.tap(find.text('Choose'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Berlin'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Choose'));
      await tester.pumpAndSettle();
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('City: Berlin'), findsOneWidget);
      expect(changes, ['Berlin']);
    });
  });

  group('exercise 4: AppTokens', () {
    test('copyWith replaces only the given fields', () {
      final t = AppTokens.light.copyWith(gap: 20);
      expect(t.gap, 20);
      expect(t.success, AppTokens.light.success);
      expect(t.danger, AppTokens.light.danger);
    });

    test('light and dark differ in colour', () {
      expect(AppTokens.light.success, isNot(AppTokens.dark.success));
      expect(AppTokens.light.danger, isNot(AppTokens.dark.danger));
    });

    test('lerp interpolates every field', () {
      const a = AppTokens(success: Color(0xFF000000), danger: Color(0xFF000000), gap: 0);
      const b = AppTokens(success: Color(0xFFFFFFFF), danger: Color(0xFF0000FF), gap: 10);
      final mid = a.lerp(b, 0.5);
      expect(mid.gap, 5);
      expect(mid.success.toARGB32(), Color.lerp(a.success, b.success, 0.5)!.toARGB32());
      expect(mid.danger.toARGB32(), Color.lerp(a.danger, b.danger, 0.5)!.toARGB32());
      expect(identical(a.lerp(null, 0.5), a), isTrue, reason: 'lerp with null returns this');
    });

    testWidgets('appTheme carries the tokens and the seeded scheme', (tester) async {
      final light = appTheme(Brightness.light);
      final dark = appTheme(Brightness.dark);
      expect(light.colorScheme.brightness, Brightness.light);
      expect(dark.colorScheme.brightness, Brightness.dark);
      expect(
        light.colorScheme.primary,
        ColorScheme.fromSeed(seedColor: const Color(0xFF3F51B5)).primary,
      );
      expect(light.extension<AppTokens>(), AppTokens.light);
      expect(dark.extension<AppTokens>(), AppTokens.dark);
    });

    testWidgets('AppTokens.of follows the theme mode', (tester) async {
      late AppTokens seen;
      Widget app(ThemeMode mode) => MaterialApp(
        theme: appTheme(Brightness.light),
        darkTheme: appTheme(Brightness.dark),
        themeMode: mode,
        home: Builder(
          builder: (context) {
            seen = AppTokens.of(context);
            return const SizedBox();
          },
        ),
      );
      await tester.pumpWidget(app(ThemeMode.light));
      expect(seen.success, AppTokens.light.success);
      await tester.pumpWidget(app(ThemeMode.dark));
      await tester.pumpAndSettle();
      expect(seen.success, AppTokens.dark.success, reason: 'after the theme animation ends');
    });
  });

  group('exercise 5: InfoPopup', () {
    final popup = find.byKey(const ValueKey('popup'));

    Future<void> pumpPopup(WidgetTester tester, {VoidCallback? onBelow}) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                const SizedBox(height: 50),
                const Padding(
                  padding: EdgeInsets.only(left: 40),
                  child: InfoPopup(label: 'Help', info: 'Some useful text'),
                ),
                TextButton(onPressed: onBelow, child: const Text('below')),
                const SizedBox(height: 200),
                const Text('far away'),
              ],
            ),
          ),
        ),
      );
    }

    testWidgets('a tap shows the popup under the button', (tester) async {
      await pumpPopup(tester);
      expect(popup, findsNothing);
      await tester.tap(find.text('Help'));
      await tester.pump();
      expect(popup, findsOneWidget);
      expect(find.text('Some useful text'), findsOneWidget);
      final button = tester.getRect(find.widgetWithText(TextButton, 'Help'));
      final rect = tester.getRect(popup);
      expect(rect.topLeft, button.bottomLeft, reason: 'popup at $rect, button at $button');
    });

    testWidgets('the popup lives in the Overlay, not in the Column', (tester) async {
      await pumpPopup(tester);
      await tester.tap(find.text('Help'));
      await tester.pump();
      // OverlayPortal keeps the popup's element under the button, so the element tree cannot
      // tell; its render object, though, must hang under the Overlay, not under the Column.
      final column = tester.renderObject(find.byType(Column).first);
      final ancestors = <RenderObject>[];
      for (RenderObject? r = tester.renderObject(popup); r != null; r = r.parent) {
        ancestors.add(r);
      }
      expect(ancestors, isNot(contains(column)), reason: 'use an OverlayPortal or an OverlayEntry');
    });

    testWidgets('the popup covers the widgets under it', (tester) async {
      var belowTaps = 0;
      await pumpPopup(tester, onBelow: () => belowTaps++);
      await tester.tap(find.text('Help'));
      await tester.pump();
      final overlap = tester.getRect(popup).intersect(tester.getRect(find.text('below')));
      expect(overlap.isEmpty, isFalse, reason: 'the test expects the popup over "below"');
      await tester.tapAt(overlap.center);
      await tester.pump();
      expect(belowTaps, 0, reason: 'the tap should land on the popup');
      expect(popup, findsOneWidget, reason: 'a tap inside the popup keeps it open');
    });

    testWidgets('a second tap on the button hides it', (tester) async {
      await pumpPopup(tester);
      await tester.tap(find.text('Help'));
      await tester.pump();
      await tester.tap(find.text('Help'));
      await tester.pump();
      expect(popup, findsNothing);
    });

    testWidgets('a tap outside hides it', (tester) async {
      await pumpPopup(tester);
      await tester.tap(find.text('Help'));
      await tester.pump();
      await tester.tap(find.text('far away'));
      await tester.pump();
      expect(popup, findsNothing);
    });
  });
}
