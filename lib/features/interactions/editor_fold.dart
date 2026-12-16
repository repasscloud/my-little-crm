import 'dart:math' as math;
import 'dart:ui' show DisplayFeatureType;

import 'package:flutter/widgets.dart';
import 'package:iphone_duo/iphone_duo.dart';

/// A fold or hinge across the window, as the platform reports it (#67).
typedef EditorFold = ({Rect rect, Axis axis});

/// The fold the editor keeps off, from the two sources this app can verify:
///
/// * the iPhone Duo's fold region from `iphone_duo` (iOS 27.1 and later,
///   through `DuoScope`): `DuoDevice.regionsOf(context).fold`, its `frame`
///   including the margins Apple keeps tappable things out of. Only while
///   the Duo is part folded: open flat, the screen is one surface and half of
///   it is too narrow for the form;
/// * `MediaQuery.displayFeatures` (Android foldables), ignoring cutouts, as
///   the list/detail panes do (#66).
///
/// Null when neither reports a fold: the editor is then laid out exactly as
/// before. The hinge angle is never read.
EditorFold? editorFold(BuildContext context) {
  final duo = DuoDevice.regionsOf(context).fold;
  if (duo != null && duo.isActive) return (rect: duo.frame, axis: duo.axis);
  for (final feature in MediaQuery.displayFeaturesOf(context)) {
    if (feature.type == DisplayFeatureType.cutout) continue;
    final bounds = feature.bounds;
    return (
      rect: bounds,
      axis: bounds.height > bounds.width ? Axis.vertical : Axis.horizontal,
    );
  }
  return null;
}

/// Gives the editor the part of the window off the fold (#67).
///
/// * A fold across the window (the Duo upright or stood as a tabletop, a
///   flip phone half open): the editor gets the part above it, like a
///   laptop's screen, and the keyboard rises in the part below. A keyboard
///   taller than that part pushes the bottom up further: the larger of the
///   two is used, never their sum, and the editor's own view insets are
///   then zero so nothing pads for the keyboard twice.
/// * A fold down the window (the Duo on its side or held as a book): the
///   end half, beside it.
/// * No fold reported: [child] as it is.
class EditorFoldFrame extends StatelessWidget {
  const EditorFoldFrame({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final fold = editorFold(context);
    if (fold == null) return child;
    final data = MediaQuery.of(context);
    final window = data.size;
    final rect = fold.rect;
    if (fold.axis == Axis.horizontal) {
      if (rect.top <= 0 || rect.top >= window.height) return child;
      final below = math.max(window.height - rect.top, data.viewInsets.bottom);
      return Padding(
        padding: EdgeInsets.only(bottom: below),
        child: MediaQuery(
          data: data.copyWith(
            size: Size(window.width, window.height - below),
            viewInsets: data.viewInsets.copyWith(bottom: 0),
            padding: data.padding.copyWith(bottom: 0),
            viewPadding: data.viewPadding.copyWith(bottom: 0),
          ),
          child: child,
        ),
      );
    }
    if (rect.right <= 0 || rect.left >= window.width) return child;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    // The end half: right of the fold, or left of it in a right-to-left
    // language.
    final clear = rtl
        ? EdgeInsets.only(right: window.width - rect.left)
        : EdgeInsets.only(left: rect.right);
    EdgeInsets inside(EdgeInsets insets) => EdgeInsets.fromLTRB(
      clear.left > 0 ? 0 : insets.left,
      insets.top,
      clear.right > 0 ? 0 : insets.right,
      insets.bottom,
    );
    return Padding(
      padding: clear,
      child: MediaQuery(
        data: data.copyWith(
          size: clear.deflateSize(window),
          padding: inside(data.padding),
          viewPadding: inside(data.viewPadding),
        ),
        child: child,
      ),
    );
  }
}
