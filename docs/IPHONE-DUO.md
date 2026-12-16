# iPhone Duo

How My Little CRM adapts to the iPhone Duo, and what has and has not been
verified (#56, #64, #65, #66).

## Approach

- **Window size, not device model.** The shell picks its layout from the
  window's width (`LayoutBuilder`), its safe insets and any fold
  (`MediaQuery.displayFeaturesOf`). Nothing checks a model name, and no
  strip width (such as 84 pt) is hard-coded.
- **The status bar column** (the closed Duo's outer display, and the open
  Duo on its side) comes from [`iphone_duo`](https://pub.dev/packages/iphone_duo).
  `DuoScope` sits outermost in `MaterialApp.builder`
  (`lib/app.dart`). It reads iOS 27.1's `verticalBarEdge` through its plugin,
  and on other platforms or older iOS it reads the safe area. On any
  window with a column (`SideTabBar.show(context)`):
  - the four destinations, with the overdue count in the Follow-ups label and
    badge, become a `SideTabBar` capsule in the column;
  - New (a coloured `SideToolbarButton`, "Add interaction") and the
    export/import overflow (`DuoMenuItem`s behind "…") stand in the column
    through `SideToolbar`;
  - open on its side, the list and detail panes take the space the rail would
    have used;
  - a pushed party history's Back and its actions (export, rename, merge,
    delete) also go into the column through `DuoAppBar`;
  - the bottom `NavigationBar`, the floating button and the app bar's popup
    menu are not shown, so no action is there twice.
- **Everywhere else** (phones, iPad, desktop, web, Android, the Duo open
  upright) nothing changes: the `NavigationBar` or `NavigationRail`, the
  floating button and the popup menu stay as they were.
- **Safety net without a column.** Compact screens keep the lists and the
  editor sheet out of any side inset (a landscape notch, or an asymmetric
  inset the package does not treat as a column), and the rail layouts keep
  the content clear of the trailing inset.
- **Orientation.** The app sets no orientation lock. `DuoScope` is created
  with `lockPhonesUpright: false`, so the package never calls
  `SystemChrome.setPreferredOrientations`. `ios/Runner/Info.plist` allows
  portrait and both landscape orientations on iPhone.
- **Open Duo.** Two panes follow `splitPanes()` in
  `lib/features/shell/pane_layout.dart`. It accepts an optional vertical fold
  rect, from Flutter's `DisplayFeature`s today. Passing the package's
  `DuoDevice.fold` into it is left for later (see Gaps).

## Tested versions

| | Version |
| --- | --- |
| Flutter / Dart | 3.47.9 / 3.13.7 |
| Xcode | 27.2 (27B52) |
| iOS simulator runtime | iOS 27.2 (`iOS-27-2-iPhone19-4` for the iPhone Duo) |
| `iphone_duo` | 0.6.0 (built through Swift Package Manager; there is no Podfile) |

## Verification

- Widget tests (`test/features/compact_duo_test.dart`) use the package's
  `testDuoWidgets` with `DuoSimulator.closed`, plus synthetic insets: a
  column on the left, asymmetric insets without a column, 200% text with
  long party names, the keyboard open with save and cancel, and the iPhone
  (390 × 844) and Android (412 × 915) phone layouts.
- Simulator: the closed Duo (outer display) shows the side capsule, New and
  "…" in the column, with no content under it. A conventional iPhone 18 Pro
  is unchanged. The screenshots are listed in the PR for #65.

## Gaps

- **Open Duo, rotation and taps were not driven on the simulator.** This
  Xcode install has no Simulator.app (`com.apple.iphonesimulator` is
  missing), and `simctl` cannot rotate, fold or tap. So the following are
  unverified on the simulator: the open Duo, landscape, the native iOS "…"
  `UIMenu`, and the Back button in the column. They are covered by widget
  tests only.
- `DuoDevice.fold` is not yet passed to `splitPanes`, so on the open Duo the
  pane divider is not placed on the fold.
- On a real iPhone Duo (iOS 27.2.1, 16 December 2026), closed and open on its
  side were tried by hand. That found the keyboard closing as soon as it
  opened, a half-width editor and a rail on the wrong side, all since fixed.

## Editor: keyboard bar and folds (#67)

- **Signals the editor uses:**
  - `DuoDevice.regionsOf(context).fold`, from iphone_duo 0.6.0 on iOS 27.1+;
  - otherwise the first non-cutout `MediaQuery.displayFeatures` entry (Android foldables).
  - It never reads the hinge angle.
- **Fold across the window** (the Duo upright or as a tabletop, a flip phone half open): the editor dialog gets the part above the fold, and the keyboard rises below it. A keyboard taller than that lower part pushes the form up. The larger of the two is used, never their sum.
- **Open flat** (the fold reported but not active): the whole screen, across the fold.
- **Fold down the window** (part folded, as a book): the end half.
- **No signal:** unchanged.
- **Keyboard bar:** Save, Follow-up and Done appear whenever an on-screen keyboard is up, on every phone and in the dialog, because the form's own Save is then usually under the keyboard. A hardware keyboard reports no inset, so it gets no bar. Save is the editor's own `save()`: it validates, focuses the first field to fix, and runs once.
- **Verified on the iPhone Duo simulator:** closed only. The open and tabletop postures are covered by widget tests with the package's `DuoSimulator` presets; they still need checking on a device.
