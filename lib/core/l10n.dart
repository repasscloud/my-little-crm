import 'package:flutter/widgets.dart';

import '../domain/backup_format.dart';
import '../domain/models.dart';
import '../l10n/app_localizations.dart';

export '../l10n/app_localizations.dart';

/// English, for code and tests that run without a chosen language.
final AppLocalizations englishL10n = lookupAppLocalizations(const Locale('en'));

/// The languages the app is translated into, by their own names. Keep in
/// step with the .arb files (a test checks it); see docs/LOCALIZATION.md.
const appLanguages = {
  'en': 'English',
  'de': 'Deutsch',
  'es': 'Español',
  'fr': 'Français',
  'it': 'Italiano',
  'ko': '한국어',
  'pt': 'Português',
};

extension L10nContext on BuildContext {
  /// The app's text in the current language; English where no language is
  /// set up above (small test harnesses).
  AppLocalizations get l10n =>
      Localizations.of<AppLocalizations>(this, AppLocalizations) ?? englishL10n;
}

/// Keeps [l10n] for a State, so messages shown after an await (when the
/// screen may have closed) never need its context.
mixin L10nState<T extends StatefulWidget> on State<T> {
  AppLocalizations l10n = englishL10n;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    l10n = context.l10n;
  }
}

/// The app's text for code without a context (reminders): the [language]
/// chosen in Settings, else the device's first supported one, else English.
AppLocalizations l10nFor(String? language) {
  final codes = [
    ?language,
    for (final locale in WidgetsBinding.instance.platformDispatcher.locales)
      locale.languageCode,
  ];
  for (final code in codes) {
    if (appLanguages.containsKey(code)) {
      return lookupAppLocalizations(Locale(code));
    }
  }
  return englishL10n;
}

extension CommunicationMethodL10n on CommunicationMethod {
  String labelIn(AppLocalizations l10n) => switch (this) {
    CommunicationMethod.phone => l10n.methodPhone,
    CommunicationMethod.email => l10n.methodEmail,
    CommunicationMethod.sms => l10n.methodSms,
    CommunicationMethod.letter => l10n.methodLetter,
    CommunicationMethod.chat => l10n.methodChat,
    CommunicationMethod.other => l10n.methodOther,
  };
}

extension FollowUpStatusL10n on FollowUpStatus {
  String labelIn(AppLocalizations l10n) => switch (this) {
    FollowUpStatus.open => l10n.statusOpen,
    FollowUpStatus.completed => l10n.statusCompleted,
  };
}

/// A message from the domain layer (which knows no language) in the app's
/// language. Messages that name the exact fault in a damaged file are
/// technical and stay in English.
String localizedMessage(AppLocalizations l10n, String message) =>
    switch (message) {
      interactionGoneMessage => l10n.interactionGone,
      undoChangedMessage => l10n.undoChanged,
      attachmentMissingMessage => l10n.attachmentMissing,
      ledgerNotEmptyMessage => l10n.ledgerNotEmpty,
      BackupFormatException.notABackup => l10n.notABackup,
      BackupFormatException.damaged => l10n.backupDamaged,
      BackupFormatException.newer => l10n.backupNewer,
      'This file is not valid JSON.' => l10n.invalidJson,
      'This file is not a My Little CRM "Export everything" file.' =>
        l10n.notAnExport,
      'This export was made by a newer version of My Little CRM.' =>
        l10n.exportNewer,
      _ => message,
    };

/// Why an undo was refused, in the app's language.
String undoRefusedMessage(AppLocalizations l10n, StateError error) =>
    error is UndoNameClash
    ? l10n.undoNameClash(error.name)
    : localizedMessage(l10n, error.message);
