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

  List<String> _columns = const ['*'];
  final List<String> _conditions = [];
  final List<String> _order = [];
  int? _limit;

  void select(List<String> columns) {
    // A copy: the caller may change its list after the call.
    _columns = List.of(columns);
  }

  void where(String condition) {
    _conditions.add(condition);
  }

  void orderBy(String column) {
    _order.add(column);
  }

  void orderByDesc(String column) {
    _order.add('$column DESC');
  }

  void limit(int count) {
    assert(count > 0, 'limit must be positive, got $count');
    _limit = count;
  }

  String build() {
    final sql = StringBuffer('SELECT ${_columns.join(', ')} FROM $table');
    if (_conditions.isNotEmpty)
      sql.write(' WHERE ${_conditions.join(' AND ')}');
    if (_order.isNotEmpty) sql.write(' ORDER BY ${_order.join(', ')}');
    final limit = _limit;
    if (limit != null) sql.write(' LIMIT $limit');
    return sql.toString();
  }
}
