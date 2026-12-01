import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Exercise 2. Where the app reads the current time from, so that tests can choose it.
///
/// In the app it is `DateTime.now`; a test overrides it with a function that returns a fixed
/// time.
final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

/// Exercise 2. Greets the user by the time of day read from [clockProvider]:
/// `Good morning, <name>` from 05:00 to 11:59, `Good afternoon, <name>` from 12:00 to 17:59,
/// `Good evening, <name>` otherwise.
class Greeting extends ConsumerWidget {
  const Greeting({super.key, required this.name});

  final String name;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hour = ref.watch(clockProvider)().hour;
    final part = switch (hour) {
      >= 5 && < 12 => 'morning',
      >= 12 && < 18 => 'afternoon',
      _ => 'evening',
    };
    return Text('Good $part, $name');
  }
}
