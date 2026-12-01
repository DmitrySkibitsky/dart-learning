import 'package:flutter/widgets.dart';

/// How many elements a subtree has, and how many of them own a render object.
typedef TreeStats = ({int elements, int renderObjects});

/// Exercise 4. Counts the elements of the subtree that starts at [root]
/// ([root] included), and how many of them are [RenderObjectElement]s.
TreeStats countTrees(Element root) {
  throw UnimplementedError('lesson 22, exercise 4');
}

/// Exercise 4. The runtime types of the widgets from [context]'s own widget
/// up to the root, nearest first, e.g. `[SizedBox, Center, MyApp, ...]`.
/// Stop after [limit] entries.
List<Type> widgetPath(BuildContext context, {int limit = 1 << 30}) {
  throw UnimplementedError('lesson 22, exercise 4');
}
