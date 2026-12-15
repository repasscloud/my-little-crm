import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// Keyboard shortcuts for the home shell (#71).

class NewInteractionIntent extends Intent {
  const NewInteractionIntent();
}

class FindIntent extends Intent {
  const FindIntent();
}

/// Escape on the shell. Its own intent, mapped close to the focused widget,
/// so a focused text field (which keeps Escape for itself on macOS) still
/// lets the shell clear the search or the selection.
class ShellEscapeIntent extends Intent {
  const ShellEscapeIntent();
}

class GoToDestinationIntent extends Intent {
  const GoToDestinationIntent(this.index);
  final int index;
}

/// Overrides [kIsWeb] in tests, to check what the web demo registers.
@visibleForTesting
bool? debugWebOverride;

bool get _isWeb => debugWebOverride ?? kIsWeb;

/// Apple platforms use Command; everything else uses Control.
bool usesCommandKey(TargetPlatform platform) =>
    platform == TargetPlatform.macOS || platform == TargetPlatform.iOS;

/// Whether to show shortcut hints: on desktops, where a keyboard is the norm.
bool showsShortcutHints(TargetPlatform platform) =>
    !_isWeb &&
    switch (platform) {
      TargetPlatform.macOS ||
      TargetPlatform.windows ||
      TargetPlatform.linux => true,
      _ => false,
    };

/// The hint for Command/Control plus [key], such as "⌘N" or "Ctrl+N".
String shortcutHint(TargetPlatform platform, String key) =>
    usesCommandKey(platform) ? '⌘$key' : 'Ctrl+$key';

/// The shell's shortcuts on [platform].
///
/// In a browser (the web demo) Command/Control with N, F, W or a digit
/// already mean new window, find in page, close tab and switch tab. The demo
/// leaves them to the browser and registers none of them; Escape still
/// works, as it only acts inside the app.
Map<ShortcutActivator, Intent> shellShortcuts(TargetPlatform platform) {
  const escape = {
    SingleActivator(LogicalKeyboardKey.escape): ShellEscapeIntent(),
  };
  if (_isWeb) return escape;
  final command = usesCommandKey(platform);
  SingleActivator chord(LogicalKeyboardKey key) => SingleActivator(
    key,
    meta: command,
    control: !command,
    // Holding the keys must not open a second editor.
    includeRepeats: false,
  );
  return {
    chord(LogicalKeyboardKey.keyN): const NewInteractionIntent(),
    chord(LogicalKeyboardKey.keyF): const FindIntent(),
    chord(LogicalKeyboardKey.digit1): const GoToDestinationIntent(0),
    chord(LogicalKeyboardKey.digit2): const GoToDestinationIntent(1),
    chord(LogicalKeyboardKey.digit3): const GoToDestinationIntent(2),
    chord(LogicalKeyboardKey.digit4): const GoToDestinationIntent(3),
    ...escape,
  };
}
