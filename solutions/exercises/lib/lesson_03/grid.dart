/// Exercise 4a: where [target] first occurs in [grid], scanning rows top to bottom and
/// each row left to right.
///
/// Returns `'row R, column C'` (zero-based) or `'not found'`. Rows may differ in length
/// or be empty. Stop scanning as soon as the target is found.
String findInGrid(List<List<int>> grid, int target) {
  var result = 'not found';
  search:
  for (var r = 0; r < grid.length; r++) {
    for (var c = 0; c < grid[r].length; c++) {
      if (grid[r][c] == target) {
        result = 'row $r, column $c';
        break search;
      }
    }
  }
  return result;
}

/// Exercise 4b: the indices of the rows of [grid] that contain no negative number, in
/// order. An empty row has no negative numbers.
///
/// Leave a row at its first negative number; do not keep a flag per row.
List<int> rowsWithoutNegatives(List<List<int>> grid) {
  final result = <int>[];
  rows:
  for (var r = 0; r < grid.length; r++) {
    for (final cell in grid[r]) {
      if (cell < 0) continue rows;
    }
    result.add(r);
  }
  return result;
}
