import 'package:flutter/material.dart';

/// Spacing scale (logical pixels), so screens share one rhythm (#70).
abstract final class AppSpace {
  static const xs = 4.0;
  static const s = 8.0;
  static const m = 12.0;
  static const l = 16.0;
  static const xl = 24.0;
  static const xxl = 32.0;
}

/// The app's look: Material 3 from the original blue seed, in a light and a
/// dark scheme that follow the system setting (#70).
///
/// Calm and professional: tonal surfaces instead of shadows, one corner
/// radius per kind of surface, and a type scale tuned for scanning a ledger
/// (party names stand out, summaries read easily, dates line up in
/// tabular figures). Keyboard focus is always visible.
abstract final class AppTheme {
  static const seed = Color(0xff315dce);

  static ThemeData get light => _build(Brightness.light);
  static ThemeData get dark => _build(Brightness.dark);

  /// Dates and times: tabular figures, so a column of them lines up.
  static const tabular = [FontFeature.tabularFigures()];

  static ThemeData _build(Brightness brightness) {
    final scheme = ColorScheme.fromSeed(
      seedColor: seed,
      brightness: brightness,
    );
    final base = ThemeData(colorScheme: scheme, useMaterial3: true);
    final text = base.textTheme.copyWith(
      titleMedium: base.textTheme.titleMedium?.copyWith(
        fontWeight: FontWeight.w600,
      ),
      titleSmall: base.textTheme.titleSmall?.copyWith(
        fontWeight: FontWeight.w600,
        letterSpacing: 0.1,
      ),
      bodyMedium: base.textTheme.bodyMedium?.copyWith(height: 1.35),
      labelMedium: base.textTheme.labelMedium?.copyWith(
        color: scheme.onSurfaceVariant,
        fontFeatures: tabular,
        letterSpacing: 0.2,
      ),
    );
    final focusRing = BorderSide(color: scheme.primary, width: 2);
    final radius = BorderRadius.circular(12);
    return base.copyWith(
      textTheme: text,
      // A clearly visible keyboard focus highlight on every ink surface.
      focusColor: scheme.primary.withValues(alpha: 0.16),
      scaffoldBackgroundColor: scheme.surface,
      appBarTheme: AppBarTheme(
        backgroundColor: scheme.surface,
        foregroundColor: scheme.onSurface,
        scrolledUnderElevation: 2,
        titleTextStyle: text.titleLarge?.copyWith(color: scheme.onSurface),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: scheme.surfaceContainerLow,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(color: scheme.outlineVariant),
        ),
        clipBehavior: Clip.antiAlias,
      ),
      listTileTheme: ListTileThemeData(
        contentPadding: const EdgeInsets.symmetric(horizontal: AppSpace.l),
        minVerticalPadding: AppSpace.m,
        selectedColor: scheme.onSecondaryContainer,
        selectedTileColor: scheme.secondaryContainer,
        iconColor: scheme.onSurfaceVariant,
        shape: RoundedRectangleBorder(borderRadius: radius),
      ),
      inputDecorationTheme: InputDecorationTheme(
        border: const OutlineInputBorder(),
        focusedBorder: OutlineInputBorder(borderSide: focusRing),
        errorStyle: TextStyle(color: scheme.error),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: scheme.surfaceContainerHigh,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: scheme.inverseSurface,
        contentTextStyle: text.bodyMedium?.copyWith(
          color: scheme.onInverseSurface,
        ),
        actionTextColor: scheme.inversePrimary,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: scheme.surfaceContainer,
        indicatorColor: scheme.secondaryContainer,
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: scheme.surface,
        indicatorColor: scheme.secondaryContainer,
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: scheme.primaryContainer,
        foregroundColor: scheme.onPrimaryContainer,
        elevation: 2,
        focusElevation: 4,
      ),
      badgeTheme: BadgeThemeData(
        backgroundColor: scheme.error,
        textColor: scheme.onError,
      ),
      dividerTheme: DividerThemeData(color: scheme.outlineVariant),
      // Buttons draw a ring, not just a tint, when focused from a keyboard.
      textButtonTheme: TextButtonThemeData(
        style: ButtonStyle(side: _focusSide(focusRing)),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: ButtonStyle(side: _focusSide(focusRing)),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: ButtonStyle(
          side: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.focused)
                ? focusRing
                : BorderSide(color: scheme.outline),
          ),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: ButtonStyle(side: _focusSide(focusRing)),
      ),
    );
  }

  static WidgetStateProperty<BorderSide?> _focusSide(BorderSide ring) =>
      WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.focused) ? ring : null,
      );
}
