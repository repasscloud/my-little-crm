import 'dart:ui' show DisplayFeature, DisplayFeatureType, Rect;

/// List/detail pane sizing for the expanded layout (#66).
const paneListMinWidth = 320.0;
const paneListMaxWidth = 440.0;
const paneDetailMinWidth = 360.0;
const paneDividerWidth = 1.0;

/// Width of the navigation rail that sits beside the panes, plus its divider.
const railWidth = 80.0 + paneDividerWidth;
const extendedRailWidth = 256.0 + paneDividerWidth;

/// How a content area is shared between a list and its detail.
class PaneSplit {
  const PaneSplit({required this.listWidth, required this.gap});

  /// Width of the list pane, from the content area's leading edge.
  final double listWidth;

  /// Space between the panes: the divider, or a fold or hinge.
  final double gap;

  @override
  bool operator ==(Object other) =>
      other is PaneSplit && other.listWidth == listWidth && other.gap == gap;

  @override
  int get hashCode => Object.hash(listWidth, gap);

  @override
  String toString() => 'PaneSplit(list: $listWidth, gap: $gap)';
}

/// Splits a content area [width] wide into a list and a detail pane, or
/// returns null when both cannot fit at a usable width, so the caller shows
/// one pane instead.
///
/// The list takes 40% of the width, kept between [paneListMinWidth] and
/// [paneListMaxWidth], and the detail always keeps at least
/// [paneDetailMinWidth].
///
/// [fold] is a vertical fold or hinge in the same coordinates (0 is the
/// content area's leading edge), from Flutter's display features or from a
/// platform plugin. When it crosses the content area, the divider is placed on
/// it and nothing is laid out underneath it; the list may then be wider than
/// [paneListMaxWidth], but each side still needs its minimum width.
PaneSplit? splitPanes(double width, {Rect? fold}) {
  if (fold != null && fold.right > 0 && fold.left < width) {
    final gap = fold.width < paneDividerWidth ? paneDividerWidth : fold.width;
    final list = fold.left;
    if (list < paneListMinWidth || width - list - gap < paneDetailMinWidth) {
      return null;
    }
    return PaneSplit(listWidth: list, gap: gap);
  }
  var list = (width * 0.4).clamp(paneListMinWidth, paneListMaxWidth);
  if (width - list - paneDividerWidth < paneDetailMinWidth) {
    list = width - paneDividerWidth - paneDetailMinWidth;
  }
  if (list < paneListMinWidth) return null;
  return PaneSplit(listWidth: list, gap: paneDividerWidth);
}

/// The first fold or hinge that splits the window into left and right parts,
/// in window coordinates; null when there is none (most devices).
Rect? verticalFold(Iterable<DisplayFeature> features) {
  for (final feature in features) {
    if (feature.type == DisplayFeatureType.cutout) continue;
    final bounds = feature.bounds;
    if (bounds.height > bounds.width) return bounds;
  }
  return null;
}
