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

  static String nameOf(BuildContext context) =>
      _of(context, UserField.name).name;

  static int ageOf(BuildContext context) => _of(context, UserField.age).age;

  static UserScope _of(BuildContext context, UserField field) {
    final scope = InheritedModel.inheritFrom<UserScope>(context, aspect: field);
    if (scope == null) {
      throw FlutterError('No UserScope above this context.');
    }
    return scope;
  }

  @override
  bool updateShouldNotify(UserScope oldWidget) =>
      name != oldWidget.name || age != oldWidget.age;

  @override
  bool updateShouldNotifyDependent(
    UserScope oldWidget,
    Set<UserField> dependencies,
  ) {
    return dependencies.any(
      (field) => switch (field) {
        UserField.name => name != oldWidget.name,
        UserField.age => age != oldWidget.age,
      },
    );
  }
}
