import 'package:flutter/widgets.dart';

/// How many elements a subtree has, and how many of them own a render object.
typedef TreeStats = ({int elements, int renderObjects});

/// Exercise 4. Counts the elements of the subtree that starts at [root]
/// ([root] included), and how many of them are [RenderObjectElement]s.
TreeStats countTrees(Element root) {
  var elements = 0;
  var renderObjects = 0;
  void visit(Element element) {
    elements++;
    if (element is RenderObjectElement) renderObjects++;
    element.visitChildElements(visit);
  }

  visit(root);
  return (elements: elements, renderObjects: renderObjects);
}

/// Exercise 4. The runtime types of the widgets from [context]'s own widget
/// up to the root, nearest first, e.g. `[SizedBox, Center, MyApp, ...]`.
/// Stop after [limit] entries.
List<Type> widgetPath(BuildContext context, {int limit = 1 << 30}) {
  final path = <Type>[context.widget.runtimeType];
  context.visitAncestorElements((element) {
    if (path.length >= limit) return false;
    path.add(element.widget.runtimeType);
    return true;
  });
  return path;
}
