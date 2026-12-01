import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Where user names come from. Tests replace it with a fake.
abstract interface class UserRepository {
  Future<String> fetchName(int id);
}

/// The app's repository. A real app would talk to a server here.
final userRepositoryProvider = Provider<UserRepository>(
  (ref) => throw UnimplementedError('override userRepositoryProvider'),
);

/// Exercise 3. The name of the user with the given id, from [userRepositoryProvider].
final userNameProvider = FutureProvider.family<String, int>(
  (ref, id) => ref.watch(userRepositoryProvider).fetchName(id),
);

/// Exercise 3. Shows the name of user [id] from [userNameProvider].
///
/// - First load: `Text('loading')`.
/// - Error: `Text('Error: <error>')` and a `TextButton` "Retry" that loads the name again.
/// - Data: `Text(name)` and a `TextButton` "Reload" that loads it again. While a reload or a
///   retry runs, the previous name (or error) stays on screen and a `LinearProgressIndicator`
///   is shown under it.
class UserNameView extends ConsumerWidget {
  const UserNameView({super.key, required this.id});

  final int id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final name = ref.watch(userNameProvider(id));
    void reload() => ref.invalidate(userNameProvider(id));
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        switch (name) {
          AsyncData(:final value) => Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(value),
              TextButton(onPressed: reload, child: const Text('Reload')),
            ],
          ),
          AsyncError(:final error) => Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Error: $error'),
              TextButton(onPressed: reload, child: const Text('Retry')),
            ],
          ),
          AsyncLoading() => const Text('loading'),
        },
        if (name.isLoading && (name.hasValue || name.hasError))
          const SizedBox(width: 100, child: LinearProgressIndicator()),
      ],
    );
  }
}
