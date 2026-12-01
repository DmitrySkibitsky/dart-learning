import 'dart:typed_data';

/// Exercise 3: the averages of every [window] consecutive values of [data].
///
/// Returns a list of `data.length - window + 1` values whose element `i` is the average of
/// `data[i]` to `data[i + window - 1]`, computed in O(n) time. Throws an [ArgumentError] when
/// [window] is less than 1 or greater than `data.length`.
Float64List movingAverage(Float64List data, int window) {
  if (window < 1 || window > data.length) {
    throw ArgumentError.value(window, 'window', 'must be between 1 and ${data.length}');
  }
  final result = Float64List(data.length - window + 1);
  var sum = 0.0;
  for (var i = 0; i < window; i++) {
    sum += data[i];
  }
  result[0] = sum / window;
  for (var i = window; i < data.length; i++) {
    sum += data[i] - data[i - window];
    result[i - window + 1] = sum / window;
  }
  return result;
}
