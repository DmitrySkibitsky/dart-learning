/// Exercise 5: [seconds] as hours, minutes and seconds.
///
/// `3723` is `'1h 02m 03s'`, `125` is `'2m 05s'`, `45` is `'45s'`, `0` is `'0s'`. The
/// largest unit is not padded and has no upper limit (`90061` is `'25h 01m 01s'`); the
/// smaller ones are two digits. Negative durations get a `-` in front: `-125` is
/// `'-2m 05s'`.
String formatDuration(int seconds) {
  if (seconds < 0) return '-${formatDuration(-seconds)}';
  final hours = seconds ~/ 3600;
  final minutes = seconds % 3600 ~/ 60;
  final secs = seconds % 60;
  String two(int n) => n.toString().padLeft(2, '0');
  if (hours > 0) return '${hours}h ${two(minutes)}m ${two(secs)}s';
  if (minutes > 0) return '${minutes}m ${two(secs)}s';
  return '${secs}s';
}
