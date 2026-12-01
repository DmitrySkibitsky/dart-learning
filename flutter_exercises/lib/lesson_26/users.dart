import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Where user names come from; tests replace it.
abstract interface class UserRepository {
  Future<String> fetchName(int id);
}

/// Exercise 3. The repository. The app overrides it in its `ProviderScope`;
/// reading it without an override throws an [UnimplementedError] whose
/// message names `userRepositoryProvider`.
final userRepositoryProvider = Provider<UserRepository>(
  (ref) => throw UnimplementedError('lesson 26, exercise 3'),
);

/// Exercise 3. The name of the user with the given id, fetched from
/// [userRepositoryProvider]; each id is fetched once while something
/// listens to it, and dropped when nothing does.
final userNameProvider = FutureProvider.family<String, int>(
  (ref, id) => throw UnimplementedError('lesson 26, exercise 3'),
);

/// Exercise 3. Shows `loading…` while the name of user [id] loads, then the
/// name, or `error: <error>` if fetching failed.
class UserNameText extends ConsumerWidget {
  const UserNameText({super.key, required this.id});

  final int id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    throw UnimplementedError('lesson 26, exercise 3');
  }
}
