import 'package:flutter/foundation.dart';

/// Light or dark, or whichever the device uses.
enum AppAppearance { system, light, dark }

/// The app's local preferences (#109). Kept on the device only, outside the
/// ledger, so they are not exported or imported.
@immutable
class AppSettings {
  const AppSettings({
    this.showReminderDetails = true,
    this.language,
    this.appearance = AppAppearance.system,
    this.introSeen = false,
  });

  static const defaults = AppSettings();

  /// Whether reminders show the party name and summary. When off, they show
  /// only a generic "Follow-up due", since notifications can appear on a
  /// lock screen.
  final bool showReminderDetails;

  /// The app's language as an ISO 639 code, or null to follow the device.
  final String? language;

  final AppAppearance appearance;

  /// Whether the intro shown on first open has been seen.
  final bool introSeen;

  /// Reads the known keys; anything missing or of the wrong type keeps its
  /// default.
  factory AppSettings.fromJson(Map<String, Object?> json) => AppSettings(
    showReminderDetails: switch (json['showReminderDetails']) {
      final bool value => value,
      _ => defaults.showReminderDetails,
    },
    language: switch (json['language']) {
      final String value => value,
      _ => null,
    },
    appearance: AppAppearance.values.firstWhere(
      (a) => a.name == json['appearance'],
      orElse: () => defaults.appearance,
    ),
    introSeen: json['introSeen'] == true,
  );

  Map<String, Object?> toJson() => {
    'showReminderDetails': showReminderDetails,
    'language': language,
    'appearance': appearance.name,
    'introSeen': introSeen,
  };

  AppSettings copyWith({
    bool? showReminderDetails,
    AppAppearance? appearance,
    bool? introSeen,
  }) => AppSettings(
    showReminderDetails: showReminderDetails ?? this.showReminderDetails,
    language: language,
    appearance: appearance ?? this.appearance,
    introSeen: introSeen ?? this.introSeen,
  );

  AppSettings withLanguage(String? language) => AppSettings(
    showReminderDetails: showReminderDetails,
    language: language,
    appearance: appearance,
    introSeen: introSeen,
  );

  @override
  bool operator ==(Object other) =>
      other is AppSettings &&
      other.showReminderDetails == showReminderDetails &&
      other.language == language &&
      other.appearance == appearance &&
      other.introSeen == introSeen;

  @override
  int get hashCode =>
      Object.hash(showReminderDetails, language, appearance, introSeen);
}

/// Where [AppSettings] are kept.
abstract interface class SettingsStore {
  /// The saved settings, or the defaults if there are none or they cannot be
  /// read. Never throws for a missing or corrupt store.
  Future<AppSettings> load();

  Future<void> save(AppSettings settings);
}

/// Settings that live only as long as the process: tests, the demo and the
/// web build (which never write to disk).
class MemorySettingsStore implements SettingsStore {
  MemorySettingsStore([this.value = AppSettings.defaults]);

  AppSettings value;
  int saves = 0;

  @override
  Future<AppSettings> load() async => value;

  @override
  Future<void> save(AppSettings settings) async {
    saves++;
    value = settings;
  }
}
