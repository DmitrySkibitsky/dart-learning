import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Searches for [query] on the server. Tests replace it with a fake.
typedef SearchApi = Future<List<String>> Function(String query);

final searchApiProvider = Provider<SearchApi>(
  (ref) => throw UnimplementedError('override searchApiProvider'),
);

/// How long the query must stay unchanged before a search starts.
const searchDebounce = Duration(milliseconds: 300);

/// Exercise 4. The results for the query the user is typing.
///
/// - The state starts as `AsyncData([])`.
/// - [setQuery] with a blank query (after trimming) cancels any pending search and sets
///   `AsyncData([])` at once.
/// - Otherwise the search starts only when the query has not changed for [searchDebounce]: each
///   call restarts the wait, so typing "a", "ab", "abc" quickly calls the API once, with "abc".
/// - When the search starts the state becomes `AsyncLoading`; then `AsyncData(results)` or
///   `AsyncError`.
/// - A response for a query that is no longer the latest is dropped, even if it arrives last.
/// - Disposing the provider cancels the pending wait: the API is not called afterwards.
class SearchNotifier extends Notifier<AsyncValue<List<String>>> {
  Timer? _debounce;
  var _generation = 0;

  @override
  AsyncValue<List<String>> build() {
    ref.onDispose(() => _debounce?.cancel());
    return const AsyncData([]);
  }

  void setQuery(String query) {
    _debounce?.cancel();
    final generation = ++_generation;
    final trimmed = query.trim();
    if (trimmed.isEmpty) {
      state = const AsyncData([]);
      return;
    }
    _debounce = Timer(searchDebounce, () => _search(trimmed, generation));
  }

  Future<void> _search(String query, int generation) async {
    state = const AsyncLoading();
    final result = await AsyncValue.guard(() => ref.read(searchApiProvider)(query));
    if (!ref.mounted || generation != _generation) return;
    state = result;
  }
}

final searchProvider = NotifierProvider.autoDispose<SearchNotifier, AsyncValue<List<String>>>(
  SearchNotifier.new,
);

/// Exercise 4. A `TextField` that feeds [searchProvider] and the results under it: one
/// `Text` per result, `Text('loading')` while searching, `Text('Error: <error>')` on failure.
class SearchPanel extends ConsumerWidget {
  const SearchPanel({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final results = ref.watch(searchProvider);
    return Column(
      children: [
        TextField(onChanged: ref.read(searchProvider.notifier).setQuery),
        ...switch (results) {
          AsyncData(:final value) => [for (final r in value) Text(r)],
          AsyncError(:final error) => [Text('Error: $error')],
          AsyncLoading() => [const Text('loading')],
        },
      ],
    );
  }
}
