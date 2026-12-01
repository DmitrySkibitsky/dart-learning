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

  List<String> get missing => [
    if (_trimmed(title) == null) 'title',
    if (_trimmed(body) == null) 'body',
  ];

  bool get isComplete => missing.isEmpty;

  Article build() {
    // Public fields do not promote: read each once into a local, which does.
    final title = _trimmed(this.title);
    final body = _trimmed(this.body);
    if (title == null || body == null) {
      throw StateError('missing: ${missing.join(', ')}');
    }
    return Article(title: title, body: body, subtitle: _trimmed(subtitle));
  }

  static String? _trimmed(String? text) {
    final trimmed = text?.trim();
    return trimmed == null || trimmed.isEmpty ? null : trimmed;
  }
}
