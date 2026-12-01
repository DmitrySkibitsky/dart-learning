import 'package:flutter/widgets.dart';

/// A tile that counts taps in its own [State] and shows `label:taps`.
///
/// Given code: do not change it. Exercise 1 asks what the tiles show after
/// the parent rebuilds with a different list of tiles.
class Tile extends StatefulWidget {
  const Tile({super.key, required this.label});

  final String label;

  @override
  State<Tile> createState() => _TileState();
}

class _TileState extends State<Tile> {
  int _taps = 0;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => setState(() => _taps++),
      child: Text('${widget.label}:$_taps'),
    );
  }
}

// Exercise 1. In every scenario the tile `a` was tapped twice (scenario E:
// the tile `b` once) before the parent rebuilt. Write what the tiles show
// after the rebuild, top to bottom, e.g. `['a:2', 'b:0']`.

/// A: `Column([Tile(a), Tile(b)])` becomes `Column([Tile(b), Tile(a)])`, no keys.
List<String> get predictedSwapWithoutKeys =>
    throw UnimplementedError('lesson 22, exercise 1');

/// B: the same swap, every tile has `key: ValueKey(label)`.
List<String> get predictedSwapWithValueKeys =>
    throw UnimplementedError('lesson 22, exercise 1');

/// C: `Column([Tile(a), Tile(b)])` becomes
/// `Column([Padding(child: Tile(a)), Tile(b)])`, no keys.
List<String> get predictedWrapWithoutKey =>
    throw UnimplementedError('lesson 22, exercise 1');

/// D: the same wrap, `Tile(a)` has a `GlobalKey` kept between builds.
List<String> get predictedWrapWithGlobalKey =>
    throw UnimplementedError('lesson 22, exercise 1');

/// E: `b` was tapped once; `Column([Tile(a), Tile(b)])` becomes
/// `Column([Tile(b)])`, no keys.
List<String> get predictedRemoveFirstWithoutKeys =>
    throw UnimplementedError('lesson 22, exercise 1');
