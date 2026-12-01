/// Exercise 1, part A. `final result = await showDialog<bool>(...)` shows an `AlertDialog` with
/// "Yes" and "No" buttons that pop `true` and `false`. The user taps the dark barrier outside the
/// dialog. What is `result`?
bool? barrierTapResult() => throw UnimplementedError('lesson 28, exercise 1');

/// Exercise 1, part B. A button on page A runs `await Navigator.push(context, route)`; page B
/// calls `Navigator.pop(context, 42)`. When `push` completes, is page A's `State` the same object
/// as before the push (true), or was it disposed and created again (false)?
bool pageStateSurvivesPush() => throw UnimplementedError('lesson 28, exercise 1');

/// Exercise 1, part C. A widget's `build` returns
/// `Theme(data: purpleTheme, child: Text('x', style: TextStyle(color: Theme.of(context).colorScheme.primary)))`,
/// where the app's theme has a green primary colour. Which colour does the text get: the green
/// primary of the app's theme (true) or the purple one of `purpleTheme` (false)?
bool themeOfSeesOuterTheme() => throw UnimplementedError('lesson 28, exercise 1');

/// Exercise 1, part D. `MaterialApp(theme: light, darkTheme: dark, themeMode: ThemeMode.system)`
/// runs on a system that asks for dark mode (`MediaQuery.platformBrightness` is dark). Which
/// theme does `Theme.of(context).brightness` report: `Brightness.light` or `Brightness.dark`?
/// Answer with the name, `'light'` or `'dark'`.
String brightnessInSystemDarkMode() => throw UnimplementedError('lesson 28, exercise 1');
