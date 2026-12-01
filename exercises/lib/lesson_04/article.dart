/// A finished article: what can be published. Title and body are never missing.
class Article {
  const Article({required this.title, required this.body, this.subtitle});

  final String title;
  final String body;
  final String? subtitle;
}

/// Exercise 5: an article being edited, where every field may still be missing.
///
/// - [missing] lists the required fields (`'title'`, `'body'`, in that order) that are
///   `null` or blank;
/// - [isComplete] is true when nothing is missing;
/// - [build] returns an [Article] with trimmed fields; a blank subtitle becomes `null`. It
///   throws a [StateError] whose message is `'missing: title, body'` (the missing fields)
///   when the draft is not complete.
///
/// Write it without the `!` operator and without `late`: the tests read this file.
class ArticleDraft {
  String? title;
  String? body;
  String? subtitle;

  List<String> get missing => throw UnimplementedError('lesson 04, exercise 5');

  bool get isComplete => throw UnimplementedError('lesson 04, exercise 5');

  Article build() => throw UnimplementedError('lesson 04, exercise 5');
}
