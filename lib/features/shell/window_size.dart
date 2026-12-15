/// Material 3 window-size breakpoints (#31).
const compactMaxWidth = 600.0;
const expandedMinWidth = 840.0;

/// The width class of the app's actual window (#64).
///
/// Always derived from the space the app is given (a `LayoutBuilder`'s
/// constraints), never from the device model or orientation, so a folded or
/// unfolded iPhone Duo, a rotated phone, an iPad in Split View and a resized
/// desktop window are all handled the same way.
enum WindowSizeClass {
  /// Narrower than [compactMaxWidth]: bottom navigation bar, pushed detail.
  compact,

  /// From [compactMaxWidth] up to [expandedMinWidth]: navigation rail,
  /// pushed detail.
  medium,

  /// At least [expandedMinWidth]: extended rail and list/detail side by side.
  expanded;

  static WindowSizeClass of(double width) => width < compactMaxWidth
      ? compact
      : width < expandedMinWidth
      ? medium
      : expanded;
}
