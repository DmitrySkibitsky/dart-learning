import 'package:flutter/widgets.dart';

/// The parts of a user a widget can depend on.
enum UserField { name, age }

/// Exercise 4. Provides a user's [name] and [age] so that a widget that
/// reads only the name with [nameOf] is not rebuilt when only the age
/// changes, and the other way round with [ageOf].
class UserScope extends InheritedModel<UserField> {
  const UserScope({
    super.key,
    required this.name,
    required this.age,
    required super.child,
  });

  final String name;
  final int age;

  static String nameOf(BuildContext context) {
    throw UnimplementedError('lesson 25, exercise 4');
  }

  static int ageOf(BuildContext context) {
    throw UnimplementedError('lesson 25, exercise 4');
  }

  @override
  bool updateShouldNotify(UserScope oldWidget) {
    throw UnimplementedError('lesson 25, exercise 4');
  }

  @override
  bool updateShouldNotifyDependent(
    UserScope oldWidget,
    Set<UserField> dependencies,
  ) {
    throw UnimplementedError('lesson 25, exercise 4');
  }
}
