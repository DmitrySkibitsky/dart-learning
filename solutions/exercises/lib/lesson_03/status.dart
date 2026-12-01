/// Exercise 2: the class of an HTTP status code.
///
/// `1xx` is `'informational'`, `2xx` `'success'`, `3xx` `'redirection'`, `4xx`
/// `'client error'`, `5xx` `'server error'`; anything else (`99`, `600`, `-200`) is
/// `'unknown'`. Write it as one `switch` statement over the hundreds digit.
String statusClass(int code) {
  // `~/` truncates toward zero: -150 ~/ 100 is -1, and 0..99 give 0; both land in default.
  switch (code ~/ 100) {
    case 1:
      return 'informational';
    case 2:
      return 'success';
    case 3:
      return 'redirection';
    case 4:
      return 'client error';
    case 5:
      return 'server error';
    default:
      return 'unknown';
  }
}
