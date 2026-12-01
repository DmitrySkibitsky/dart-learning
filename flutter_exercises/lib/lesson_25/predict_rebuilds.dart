import 'package:flutter/widgets.dart';

/// The names of the labels in the order their `build` ran; tests clear it.
final buildLog = <String>[];

/// Given code: do not change it.
class Score extends InheritedWidget {
  const Score({super.key, required this.value, required super.child});

  final int value;

  @override
  bool updateShouldNotify(Score oldWidget) => value != oldWidget.value;
}

/// Reads [Score] with `dependOnInheritedWidgetOfExactType`.
class WatchingLabel extends StatelessWidget {
  const WatchingLabel({super.key});

  @override
  Widget build(BuildContext context) {
    buildLog.add('watching');
    final score = context.dependOnInheritedWidgetOfExactType<Score>()!;
    return Text('watch: ${score.value}');
  }
}

/// Reads [Score] with `getInheritedWidgetOfExactType`.
class PeekingLabel extends StatelessWidget {
  const PeekingLabel({super.key});

  @override
  Widget build(BuildContext context) {
    buildLog.add('peeking');
    final score = context.getInheritedWidgetOfExactType<Score>()!;
    return Text('peek: ${score.value}');
  }
}

/// Does not read [Score] at all.
class PlainLabel extends StatelessWidget {
  const PlainLabel({super.key});

  @override
  Widget build(BuildContext context) {
    buildLog.add('plain');
    return const Text('plain');
  }
}

/// Holds the score and provides it to three `const` labels:
/// `Score(value: _value, child: const Column([WatchingLabel(),
/// PeekingLabel(), PlainLabel()]))`.
class ScoreHost extends StatefulWidget {
  const ScoreHost({super.key});

  @override
  State<ScoreHost> createState() => ScoreHostState();
}

class ScoreHostState extends State<ScoreHost> {
  int _value = 1;

  void setValue(int value) => setState(() => _value = value);

  @override
  Widget build(BuildContext context) {
    return Score(
      value: _value,
      child: const Column(
        children: [WatchingLabel(), PeekingLabel(), PlainLabel()],
      ),
    );
  }
}

// Exercise 1. The host was built with value 1, then the log was cleared.

/// A: `setValue(2)` and a frame: which labels build, in order?
List<String> get predictedRebuildsOnChange =>
    throw UnimplementedError('lesson 25, exercise 1');

/// B: after A, `setValue(2)` again and a frame: which labels build?
List<String> get predictedRebuildsOnSameValue =>
    throw UnimplementedError('lesson 25, exercise 1');

/// C: after A, what do the three labels show, top to bottom?
List<String> get predictedTextsAfterChange =>
    throw UnimplementedError('lesson 25, exercise 1');
