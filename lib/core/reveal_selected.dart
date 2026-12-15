import 'package:flutter/widgets.dart';

/// Keeps a selected row of a scrolling list in view (#66).
///
/// When [selected], the row is scrolled just far enough to be fully visible
/// as soon as it is shown and again whenever the list changes width (a
/// rotation, fold, Split View or window resize reflows the rows above it).
/// Unselected rows, and rows already in view, never move the list.
class RevealSelected extends StatefulWidget {
  const RevealSelected({
    super.key,
    required this.selected,
    required this.child,
  });
  final bool selected;
  final Widget child;
  @override
  State<RevealSelected> createState() => _RevealSelectedState();
}

class _RevealSelectedState extends State<RevealSelected> {
  double? _revealedAt;

  void _reveal() {
    if (!mounted || !widget.selected) return;
    for (final policy in [
      ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
      ScrollPositionAlignmentPolicy.keepVisibleAtStart,
    ]) {
      Scrollable.ensureVisible(context, alignmentPolicy: policy);
    }
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      if (!widget.selected) {
        _revealedAt = null;
      } else if (constraints.maxWidth != _revealedAt) {
        _revealedAt = constraints.maxWidth;
        WidgetsBinding.instance.addPostFrameCallback((_) => _reveal());
      }
      return widget.child;
    },
  );
}
