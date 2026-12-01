import 'package:material_ui/material_ui.dart';

/// Exercise 5. A button that shows a note in a popup under itself.
///
/// - A `TextButton` with [label]. Tapping it shows the popup, tapping it again hides it.
/// - The popup is drawn in the nearest `Overlay`, above everything else on the page, with its
///   top-left corner at the button's bottom-left corner. It holds `Text(info)` on a `Material`
///   with `elevation: 4`, and has the key `ValueKey('popup')`.
/// - A tap anywhere outside the button and the popup hides it; a tap inside the popup does not.
class InfoPopup extends StatefulWidget {
  const InfoPopup({super.key, required this.label, required this.info});

  final String label;
  final String info;

  @override
  State<InfoPopup> createState() => _InfoPopupState();
}

class _InfoPopupState extends State<InfoPopup> {
  final _controller = OverlayPortalController();
  // The button and the popup form one region: a tap in either is not "outside".
  final _regionGroup = Object();

  @override
  Widget build(BuildContext context) {
    return OverlayPortal.overlayChildLayoutBuilder(
      controller: _controller,
      overlayChildBuilder: (context, info) {
        final anchor = MatrixUtils.transformRect(
          info.childPaintTransform,
          Offset.zero & info.childSize,
        );
        return Positioned(
          left: anchor.left,
          top: anchor.bottom,
          child: TapRegion(
            groupId: _regionGroup,
            onTapOutside: (_) => _controller.hide(),
            child: Material(
              key: const ValueKey('popup'),
              elevation: 4,
              child: Padding(padding: const EdgeInsets.all(8), child: Text(widget.info)),
            ),
          ),
        );
      },
      child: TapRegion(
        groupId: _regionGroup,
        child: TextButton(onPressed: _controller.toggle, child: Text(widget.label)),
      ),
    );
  }
}
