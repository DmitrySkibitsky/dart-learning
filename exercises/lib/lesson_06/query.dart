/// Exercise 4: a URL query string for a search page.
///
/// Parameters in this order, each only when it says something:
/// - `q`: the trimmed [search], left out when null or blank;
/// - `page`: left out for the first page;
/// - `tag`: once per tag, in order;
/// - `archived=1`: only when [archived] is true.
///
/// Values are encoded with [Uri.encodeQueryComponent]. No parameters give `''`; otherwise
/// the result starts with `?`: `?q=dart&page=2&tag=a&tag=b&archived=1`.
///
/// Build the list of `name=value` parts with one collection literal (`if`, `for`).
String buildQuery({
  String? search,
  int page = 1,
  List<String> tags = const [],
  bool archived = false,
}) {
  throw UnimplementedError('lesson 06, exercise 4');
}
