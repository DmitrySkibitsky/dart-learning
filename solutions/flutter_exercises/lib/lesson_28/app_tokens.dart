import 'dart:ui' show lerpDouble;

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

  static const light = AppTokens(
    success: Color(0xFF2E7D32),
    danger: Color(0xFFC62828),
    gap: 12,
  );

  static const dark = AppTokens(
    success: Color(0xFF81C784),
    danger: Color(0xFFEF9A9A),
    gap: 12,
  );

  static AppTokens of(BuildContext context) => Theme.of(context).extension<AppTokens>()!;

  @override
  AppTokens copyWith({Color? success, Color? danger, double? gap}) => AppTokens(
    success: success ?? this.success,
    danger: danger ?? this.danger,
    gap: gap ?? this.gap,
  );

  @override
  AppTokens lerp(covariant ThemeExtension<AppTokens>? other, double t) {
    if (other is! AppTokens) return this;
    return AppTokens(
      success: Color.lerp(success, other.success, t)!,
      danger: Color.lerp(danger, other.danger, t)!,
      gap: lerpDouble(gap, other.gap, t)!,
    );
  }
}

/// Exercise 4. The app's theme for [brightness]: a `ColorScheme` generated from the seed colour
/// `Color(0xFF3F51B5)` for that brightness, and the matching [AppTokens].
ThemeData appTheme(Brightness brightness) => ThemeData(
  colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF3F51B5), brightness: brightness),
  extensions: [brightness == Brightness.dark ? AppTokens.dark : AppTokens.light],
);
