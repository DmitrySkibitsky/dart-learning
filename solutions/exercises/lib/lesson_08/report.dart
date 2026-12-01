/// Exercise 4: a report whose summary is expensive to build.
///
/// - [summary] is built on the first read, never in the constructor and never twice: a
///   report nobody reads costs nothing. [summaryBuilds] counts the builds.
///   Format: `count=3, total=6, max=3`; for no values: `count=0`.
/// - [title] is set once after creation. Reading it before that, or setting it a second
///   time, throws an [Error] (Dart has a field modifier that does exactly this).
///
/// You may replace the getters and setters below with fields, as long as the names and the
/// types stay the same.
class Report {
  final List<int> values;

  /// How many times [summary] has been built.
  int summaryBuilds = 0;

  Report(this.values);

  /// `count=N, total=T, max=M`, or `count=0` without values.
  // A late initializer may use `this`: it runs on the first read, after construction.
  late final String summary = _buildSummary();

  late final String title;

  String _buildSummary() {
    summaryBuilds++;
    if (values.isEmpty) return 'count=0';
    final total = values.fold(0, (sum, v) => sum + v);
    final max = values.reduce((a, b) => a > b ? a : b);
    return 'count=${values.length}, total=$total, max=$max';
  }
}
