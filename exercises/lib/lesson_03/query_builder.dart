/// Exercise 6: a builder for a simple SQL `SELECT`, configured with cascades.
///
/// ```dart
/// final sql = (QueryBuilder('users')
///       ..select(['id', 'name'])
///       ..where('age > 18')
///       ..where('active')
///       ..orderByDesc('created_at')
///       ..limit(10))
///     .build();
/// // SELECT id, name FROM users WHERE age > 18 AND active ORDER BY created_at DESC LIMIT 10
/// ```
///
/// - no `select`: `*`; a later `select` replaces the columns;
/// - every `where` adds a condition, joined with `AND`;
/// - `orderBy`/`orderByDesc` add sort keys in call order, joined with `, `;
/// - `limit` must be positive (a bug in the caller otherwise: assert it); the last one wins;
/// - parts that were not configured are left out; parts are separated by one space.
///
/// The configuring methods return `void`: callers chain them with `..`, not `.`.
class QueryBuilder {
  QueryBuilder(this.table);

  final String table;

  void select(List<String> columns) {
    throw UnimplementedError('lesson 03, exercise 6');
  }

  void where(String condition) {
    throw UnimplementedError('lesson 03, exercise 6');
  }

  void orderBy(String column) {
    throw UnimplementedError('lesson 03, exercise 6');
  }

  void orderByDesc(String column) {
    throw UnimplementedError('lesson 03, exercise 6');
  }

  void limit(int count) {
    throw UnimplementedError('lesson 03, exercise 6');
  }

  String build() {
    throw UnimplementedError('lesson 03, exercise 6');
  }
}
