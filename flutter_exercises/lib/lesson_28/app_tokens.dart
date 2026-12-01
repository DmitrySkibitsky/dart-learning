import 'package:material_ui/material_ui.dart';

/// Exercise 4. The app's own design tokens, carried by its `ThemeData`.
///
/// - [success] and [danger] are colours that `ColorScheme` has no slot for; [gap] is the space
///   between blocks, in logical pixels.
/// - [light] and [dark] are the values for each brightness.
/// - [copyWith] replaces the given fields; [lerp] interpolates every field (colours with
///   `Color.lerp`, numbers with `lerpDouble`) and returns `this` when `other` is not an
///   [AppTokens].
/// - [AppTokens.of] reads the tokens of the nearest `Theme`; a theme without them is a
///   programming error.
@immutable
class AppTokens extends ThemeExtension<AppTokens> {
  const AppTokens({required this.success, required this.danger, required this.gap});

  final Color success;
  final Color danger;
  final double gap;

  static AppTokens get light => throw UnimplementedError('lesson 28, exercise 4');

  static AppTokens get dark => throw UnimplementedError('lesson 28, exercise 4');

  static AppTokens of(BuildContext context) => throw UnimplementedError('lesson 28, exercise 4');

  @override
  AppTokens copyWith({Color? success, Color? danger, double? gap}) =>
      throw UnimplementedError('lesson 28, exercise 4');

  @override
  AppTokens lerp(covariant ThemeExtension<AppTokens>? other, double t) =>
      throw UnimplementedError('lesson 28, exercise 4');
}

/// Exercise 4. The app's theme for [brightness]: a `ColorScheme` generated from the seed colour
/// `Color(0xFF3F51B5)` for that brightness, and the matching [AppTokens].
ThemeData appTheme(Brightness brightness) => throw UnimplementedError('lesson 28, exercise 4');
