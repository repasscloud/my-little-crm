// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for German (`de`).
class AppLocalizationsDe extends AppLocalizations {
  AppLocalizationsDe([String locale = 'de']) : super(locale);

  @override
  String get cancel => 'Abbrechen';

  @override
  String get close => 'Schließen';

  @override
  String get done => 'Fertig';

  @override
  String get undo => 'Rückgängig';

  @override
  String get undone => 'Rückgängig gemacht';

  @override
  String get undoFailed =>
      'Rückgängig machen fehlgeschlagen. Bitte versuche es erneut.';

  @override
  String get retry => 'Erneut versuchen';

  @override
  String get tryAgain => 'Erneut versuchen';

  @override
  String get error => 'Fehler';

  @override
  String get loading => 'Wird geladen';

  @override
  String get openingRecords => 'Deine Daten werden geöffnet';

  @override
  String get startupFailed =>
      'My Little CRM konnte deine Daten nicht öffnen. Es wurde nichts geändert oder gelöscht. Bitte versuche es erneut.';

  @override
  String get demoBanner =>
      'Demomodus: Dies ist eine vorübergehende Demonstration von My Little CRM. Deine Änderungen gehen verloren, wenn du diese Seite neu lädst oder schließt.';

  @override
  String get today => 'Heute';

  @override
  String get yesterday => 'Gestern';

  @override
  String get tomorrow => 'Morgen';

  @override
  String get methodPhone => 'Telefon';

  @override
  String get methodEmail => 'E-Mail';

  @override
  String get methodSms => 'SMS';

  @override
  String get methodLetter => 'Brief';

  @override
  String get methodChat => 'Chat';

  @override
  String get methodOther => 'Sonstiges';

  @override
  String get statusOpen => 'Offen';

  @override
  String get statusCompleted => 'Erledigt';

  @override
  String get navInteractions => 'Kontakte';

  @override
  String get navFollowUps => 'Wiedervorlagen';

  @override
  String get navParties => 'Parteien';

  @override
  String get navSearch => 'Suchen';

  @override
  String overdueCount(int count) {
    return '$count überfällig';
  }

  @override
  String followUpsOverdue(int count) {
    return 'Wiedervorlagen, $count überfällig';
  }

  @override
  String get addInteraction => 'Kontakt hinzufügen';

  @override
  String addInteractionShortcut(String keys) {
    return 'Kontakt hinzufügen ($keys)';
  }

  @override
  String get moreOptions => 'Weitere Optionen';

  @override
  String get selectPartyHint => 'Wähle eine Partei, um ihren Verlauf zu sehen';

  @override
  String get selectInteractionHint =>
      'Wähle einen Kontakt, um ihn im Verlauf der Partei zu sehen';

  @override
  String get keyboardShortcuts => 'Tastenkürzel';

  @override
  String shortcutRange(String first, String last) {
    return '$first bis $last';
  }

  @override
  String get shortcutSections => 'Kontakte, Wiedervorlagen, Parteien, Suchen';

  @override
  String get shortcutEscape => 'Editor schließen, Suche oder Auswahl aufheben';

  @override
  String get menuExportJson => 'Alles exportieren (JSON)';

  @override
  String get menuExportJsonNote => 'Nicht verschlüsselt';

  @override
  String get menuExportJsonLong =>
      'Alles exportieren (JSON, nicht verschlüsselt)';

  @override
  String get menuExportPdf => 'Alles exportieren (PDF)';

  @override
  String get menuExportPdfNote =>
      'Lesbarer Bericht · nicht verschlüsselt, nicht importierbar';

  @override
  String get menuExportPdfLong => 'Alles exportieren (PDF-Bericht)';

  @override
  String get menuImport => 'Export importieren';

  @override
  String get menuImportNote => 'Nur in ein leeres Register';

  @override
  String get menuImportLong => 'Export importieren (nur leeres Register)';

  @override
  String get menuBackup => 'Sichern…';

  @override
  String get menuBackupNote => 'Gesamtes Register · nicht verschlüsselt';

  @override
  String get menuBackupLong =>
      'Sichern… (gesamtes Register, nicht verschlüsselt)';

  @override
  String get menuRestore => 'Sicherung wiederherstellen…';

  @override
  String get menuRestoreNote => 'Ersetzt dieses Register';

  @override
  String get menuRestoreLong =>
      'Sicherung wiederherstellen… (ersetzt dieses Register)';

  @override
  String get settings => 'Einstellungen';

  @override
  String get settingsLanguage => 'Sprache';

  @override
  String get settingsLanguageSystem => 'Wie das Gerät';

  @override
  String get settingsAppearance => 'Erscheinungsbild';

  @override
  String get settingsAppearanceSystem => 'System';

  @override
  String get settingsAppearanceLight => 'Hell';

  @override
  String get settingsAppearanceDark => 'Dunkel';

  @override
  String get settingsReminderDetails => 'Details in Erinnerungen anzeigen';

  @override
  String get settingsReminderDetailsNote =>
      'Name der Partei und Zusammenfassung';

  @override
  String get settingsReminderHelp =>
      'Erinnerungen können auf dem Sperrbildschirm erscheinen. Ist dies aus, zeigen sie nur „Wiedervorlage fällig“. Bereits angezeigte Erinnerungen behalten ihren Text.';

  @override
  String get settingsSaveFailed =>
      'Diese Einstellung konnte nicht gespeichert werden. Sie gilt, bis die App geschlossen wird.';

  @override
  String settingsVersion(String version) {
    return 'Version $version';
  }

  @override
  String get settingsAbout => 'Über';

  @override
  String get settingsLegal => 'Rechtliches';

  @override
  String get openSourceLicences => 'Open-Source-Lizenzen';

  @override
  String get searchLicences => 'Lizenzen suchen';

  @override
  String get clearSearch => 'Suche löschen';

  @override
  String get loadingLicences => 'Lizenzen werden geladen';

  @override
  String get loadLicencesFailed =>
      'Lizenzen konnten nicht geladen werden. Bitte versuche es erneut.';

  @override
  String licenceCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Hinweise',
      one: '1 Hinweis',
    );
    return '$_temp0';
  }

  @override
  String get contactSupport => 'Support kontaktieren';

  @override
  String contactSupportFailed(String email) {
    return 'Es konnte keine E-Mail-App geöffnet werden. Schreib an $email.';
  }

  @override
  String get newInteraction => 'Neuer Kontakt';

  @override
  String get editInteraction => 'Kontakt bearbeiten';

  @override
  String get partyField => 'Firma oder Person';

  @override
  String get partyFieldHelp =>
      'Ändern, um den Kontakt einer anderen Partei zuzuordnen';

  @override
  String get partyRequired => 'Gib eine Firma oder Person ein';

  @override
  String get summaryField => 'Was wurde besprochen?';

  @override
  String get summaryRequired => 'Gib eine Zusammenfassung ein';

  @override
  String get methodField => 'Art';

  @override
  String get contactField => 'Ansprechperson (optional)';

  @override
  String get phoneField => 'Telefonnummer (optional)';

  @override
  String get emailField => 'E-Mail-Adresse (optional)';

  @override
  String get referencesField => 'Referenznummern (durch Kommas getrennt)';

  @override
  String get commitmentField => 'Vereinbarung oder Zusage (optional)';

  @override
  String occurredAt(String when) {
    return 'Zeitpunkt: $when';
  }

  @override
  String get futureDateHint =>
      'Dieses Datum liegt in der Zukunft. Du kannst trotzdem speichern.';

  @override
  String get addFollowUpDate => 'Wiedervorlage hinzufügen';

  @override
  String followUpAt(String when) {
    return 'Wiedervorlage: $when';
  }

  @override
  String get changeDueTime => 'Uhrzeit ändern';

  @override
  String get addDueTime => 'Uhrzeit hinzufügen (optional)';

  @override
  String get removeTime => 'Uhrzeit entfernen';

  @override
  String get removeFollowUp => 'Wiedervorlage entfernen';

  @override
  String get followUpBeforeHint =>
      'Die Wiedervorlage liegt vor dem Datum des Kontakts.';

  @override
  String get noTimeHint => 'Ohne Uhrzeit ist sie am Ende des Tages fällig.';

  @override
  String get completedHint =>
      'Diese Wiedervorlage ist erledigt. Wähle ein Datum, um sie wieder zu öffnen.';

  @override
  String get saveInteraction => 'Kontakt speichern';

  @override
  String get deleteInteraction => 'Kontakt löschen';

  @override
  String get save => 'Speichern';

  @override
  String get followUp => 'Wiedervorlage';

  @override
  String get discardTitle => 'Änderungen verwerfen?';

  @override
  String get discardBody =>
      'Deine Änderungen an diesem Kontakt sind nicht gespeichert.';

  @override
  String get keepEditing => 'Weiter bearbeiten';

  @override
  String get discard => 'Verwerfen';

  @override
  String get saveFailed =>
      'Speichern fehlgeschlagen. Bitte versuche es erneut.';

  @override
  String get interactionGone =>
      'Dieser Kontakt wurde gelöscht, daher wurde die Änderung nicht gespeichert.';

  @override
  String get deleteInteractionTitle => 'Diesen Kontakt löschen?';

  @override
  String get deleteInteractionBody =>
      'Er wird aus dem Verlauf der Partei und aus der Suche entfernt.';

  @override
  String get delete => 'Löschen';

  @override
  String get interactionDeleted => 'Kontakt gelöscht';

  @override
  String get restoreInteractionFailed =>
      'Der Kontakt konnte nicht wiederhergestellt werden.';

  @override
  String get deleteFailed =>
      'Löschen fehlgeschlagen. Bitte versuche es erneut.';

  @override
  String get attachments => 'Anhänge';

  @override
  String get attachFile => 'Dateien anhängen';

  @override
  String attachmentTooLarge(String name) {
    return '$name ist größer als 25 MB und wurde nicht angehängt.';
  }

  @override
  String get attachFailed =>
      'Die Datei konnte nicht angehängt werden. Bitte versuche es erneut.';

  @override
  String attachmentOpen(String name) {
    return '$name öffnen';
  }

  @override
  String attachmentOpenFailed(String name) {
    return '$name konnte nicht geöffnet werden. Speichere stattdessen eine Kopie.';
  }

  @override
  String attachmentSaveCopy(String name) {
    return 'Kopie von $name speichern';
  }

  @override
  String attachmentSaved(String name) {
    return 'Kopie von $name gespeichert';
  }

  @override
  String get attachmentSaveFailed =>
      'Die Datei konnte nicht gespeichert werden. Bitte versuche es erneut.';

  @override
  String attachmentRemove(String name) {
    return '$name entfernen';
  }

  @override
  String attachmentCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Anhänge',
      one: '1 Anhang',
    );
    return '$_temp0';
  }

  @override
  String get attachmentMissing =>
      'Eine angehängte Datei ist nicht mehr verfügbar.';

  @override
  String get exportNoAttachments =>
      'Angehängte Dateien sind nicht enthalten. Nutze „Sichern…“, um sie zu behalten.';

  @override
  String interactionCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Kontakte',
      one: '1 Kontakt',
    );
    return '$_temp0';
  }

  @override
  String partyCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Parteien',
      one: '1 Partei',
    );
    return '$_temp0';
  }

  @override
  String get loadingInteractions => 'Kontakte werden geladen';

  @override
  String get loadInteractionsFailed =>
      'Kontakte konnten nicht geladen werden. Bitte versuche es erneut.';

  @override
  String get noInteractionsYet => 'Noch keine Kontakte';

  @override
  String get noInteractionsYetBody =>
      'Erfasse einen Anruf, eine E-Mail oder einen Besuch, samt Zusagen oder Wiedervorlagen.';

  @override
  String get loadMoreFailed => 'Weitere konnten nicht geladen werden';

  @override
  String get loadingMoreInteractions => 'Weitere Kontakte werden geladen';

  @override
  String followUpCompletedDue(String when) {
    return 'Wiedervorlage erledigt (fällig: $when)';
  }

  @override
  String followUpOverdueDue(String when) {
    return 'Wiedervorlage überfällig (war fällig: $when)';
  }

  @override
  String followUpDue(String when) {
    return 'Wiedervorlage fällig: $when';
  }

  @override
  String get overdue => 'Überfällig';

  @override
  String get dueToday => 'Heute fällig';

  @override
  String get upcoming => 'Anstehend';

  @override
  String sectionCount(String section, int count) {
    return '$section ($count)';
  }

  @override
  String overdueWasDue(String when) {
    return 'Überfällig · war fällig: $when';
  }

  @override
  String dueAt(String when) {
    return 'Fällig: $when';
  }

  @override
  String completedWasDue(String when) {
    return 'Erledigt · war fällig: $when';
  }

  @override
  String get completeFollowUp => 'Wiedervorlage erledigen';

  @override
  String get reopenFollowUp => 'Wiedervorlage wieder öffnen';

  @override
  String get completeFailed =>
      'Wiedervorlage konnte nicht erledigt werden. Bitte versuche es erneut.';

  @override
  String get reopenFailed =>
      'Wiedervorlage konnte nicht wieder geöffnet werden. Bitte versuche es erneut.';

  @override
  String completedSummary(String summary) {
    return 'Erledigt: $summary';
  }

  @override
  String get followUpConflict =>
      'Diese Wiedervorlage wurde inzwischen geändert oder gelöscht. Es wurde nichts geändert.';

  @override
  String get loadFollowUpsFailed =>
      'Wiedervorlagen konnten nicht geladen werden. Bitte versuche es erneut.';

  @override
  String get loadingFollowUps => 'Wiedervorlagen werden geladen';

  @override
  String get noFollowUps => 'Keine offenen Wiedervorlagen';

  @override
  String get noFollowUpsBody =>
      'Alles erledigt. Wiedervorlagen, die du einem Kontakt hinzufügst, erscheinen hier nach Fälligkeit.';

  @override
  String get unknownParty => 'Unbekannte Partei';

  @override
  String recentlyCompleted(int count) {
    return 'Kürzlich erledigt ($count)';
  }

  @override
  String get filterParties => 'Parteien filtern';

  @override
  String get clearFilter => 'Filter löschen';

  @override
  String get loadPartiesFailed =>
      'Parteien konnten nicht geladen werden. Bitte versuche es erneut.';

  @override
  String get loadingParties => 'Parteien werden geladen';

  @override
  String get noPartiesYet => 'Noch keine Parteien';

  @override
  String get noPartiesYetBody =>
      'Eine Partei ist eine Firma oder Person, mit der du zu tun hast. Sie erscheint hier, sobald du einen Kontakt erfasst.';

  @override
  String noPartiesMatch(String filter) {
    return 'Keine Partei entspricht „$filter“.';
  }

  @override
  String lastContact(String when) {
    return 'Letzter Kontakt: $when';
  }

  @override
  String get noInteractions => 'Keine Kontakte';

  @override
  String deleteNamed(String name) {
    return '$name löschen';
  }

  @override
  String deletePartyTitle(String name) {
    return '„$name“ löschen?';
  }

  @override
  String get deleteEmptyPartyBody =>
      'Diese Partei hat keine Kontakte. Das kann nicht rückgängig gemacht werden.';

  @override
  String get deleteParty => 'Partei löschen';

  @override
  String partyKept(String name) {
    return '$name hat inzwischen Kontakte und wurde behalten.';
  }

  @override
  String deletedNamed(String name) {
    return '$name gelöscht';
  }

  @override
  String get deletePartyEmptyUndo =>
      'Diese Partei hat keine Kontakte. Du kannst das einige Sekunden lang rückgängig machen.';

  @override
  String deletePartyUndo(String interactions) {
    return 'Dabei werden auch $interactions gelöscht. Du kannst das einige Sekunden lang rückgängig machen.';
  }

  @override
  String deletePartyAnd(String count) {
    return 'Partei und $count löschen';
  }

  @override
  String get rename => 'Umbenennen';

  @override
  String get renameParty => 'Partei umbenennen';

  @override
  String renamedTo(String name) {
    return 'In $name umbenannt';
  }

  @override
  String get renameFailed =>
      'Umbenennen fehlgeschlagen. Bitte versuche es erneut.';

  @override
  String partyExistsTitle(String name) {
    return '„$name“ existiert bereits';
  }

  @override
  String partyExistsBody(String source, String target) {
    return '„$source“ stattdessen mit „$target“ zusammenführen? Alle Kontakte werden dorthin verschoben.';
  }

  @override
  String get merge => 'Zusammenführen';

  @override
  String get mergeInto => 'Mit anderer Partei zusammenführen';

  @override
  String get noMergeTarget => 'Es gibt keine andere Partei zum Zusammenführen.';

  @override
  String get mergeFailed =>
      'Zusammenführen fehlgeschlagen. Bitte versuche es erneut.';

  @override
  String mergeTitle(String target) {
    return 'Mit „$target“ zusammenführen?';
  }

  @override
  String mergeBody(String interactions, String source, String target) {
    return '$interactions: Verschiebung von „$source“ nach „$target“; „$source“ wird entfernt.';
  }

  @override
  String mergedInto(String name) {
    return 'Mit $name zusammengeführt';
  }

  @override
  String mergePickTitle(String name) {
    return '„$name“ zusammenführen mit…';
  }

  @override
  String get findParty => 'Partei suchen';

  @override
  String get partyActions => 'Aktionen für die Partei';

  @override
  String get exportHistory => 'Verlauf exportieren';

  @override
  String exportFormat(String format) {
    return '$format exportieren';
  }

  @override
  String get creatingPdf => 'PDF wird erstellt…';

  @override
  String get historyExported => 'Verlauf exportiert';

  @override
  String get exportHistoryFailed =>
      'Verlauf konnte nicht exportiert werden. Bitte versuche es erneut.';

  @override
  String get loadHistoryFailed =>
      'Verlauf konnte nicht geladen werden. Bitte versuche es erneut.';

  @override
  String get loadingHistory => 'Verlauf wird geladen';

  @override
  String get emptyHistory => 'Keine Kontakte mit dieser Partei';

  @override
  String get emptyHistoryBody =>
      'Hier erscheinen Kontakte, die mit dieser Partei erfasst oder ihr zugeordnet wurden.';

  @override
  String get edit => 'Bearbeiten';

  @override
  String undoNameClash(String name) {
    return 'Rückgängig nicht möglich: Eine Partei namens „$name“ existiert inzwischen.';
  }

  @override
  String get undoChanged =>
      'Rückgängig nicht möglich: Einige dieser Einträge wurden inzwischen geändert.';

  @override
  String get searchField => 'Kontakte durchsuchen';

  @override
  String get searching => 'Suche läuft';

  @override
  String get searchTitle => 'Durchsuche deine Daten';

  @override
  String get searchBody =>
      'Suche nach Partei, Ansprechperson, Zusammenfassung oder Referenznummer.';

  @override
  String get searchCleared => 'Suche gelöscht. Tippe, um erneut zu suchen.';

  @override
  String get noMatches => 'Keine Treffer';

  @override
  String noMatchesBody(String query) {
    return 'Nichts entspricht „$query“. Prüfe die Schreibweise oder versuche weniger Wörter.';
  }

  @override
  String get searchFailed => 'Suche fehlgeschlagen. Bitte versuche es erneut.';

  @override
  String get searchMoreFailed =>
      'Weitere Ergebnisse konnten nicht geladen werden.';

  @override
  String get loadingMoreResults => 'Weitere Ergebnisse werden geladen';

  @override
  String get reminderTitle => 'Wiedervorlage fällig';

  @override
  String get reminderBody => 'Öffne My Little CRM für Details.';

  @override
  String get reminderGone => 'Diese Wiedervorlage existiert nicht mehr.';

  @override
  String get remindersOff =>
      'Erinnerungen sind aus. Erlaube Mitteilungen, um an Wiedervorlagen erinnert zu werden. Falls du sie ausgeschaltet hast, schalte sie in den Einstellungen wieder ein.';

  @override
  String get notNow => 'Nicht jetzt';

  @override
  String get allowNotifications => 'Mitteilungen erlauben';

  @override
  String get backupUnavailable =>
      'Sichern und Wiederherstellen sind in der Demo nicht verfügbar.';

  @override
  String get backupNotice =>
      'Die Sicherung enthält dein gesamtes Register. Sie ist NICHT verschlüsselt: Wer die Datei öffnen kann, kann deine Daten lesen. Bewahre sie an einem sicheren Ort auf.';

  @override
  String get backupTitle => 'Alles sichern?';

  @override
  String get backupAction => 'Unverschlüsselte Sicherung erstellen';

  @override
  String get creatingBackup => 'Sicherung wird erstellt…';

  @override
  String get saveBackup => 'Sicherung speichern';

  @override
  String get backupSaved => 'Sicherung gespeichert (nicht verschlüsselt)';

  @override
  String get backupFailed =>
      'Sicherung konnte nicht erstellt werden. Bitte versuche es erneut.';

  @override
  String get chooseBackup => 'My Little CRM-Sicherung auswählen';

  @override
  String get restoreFailed =>
      'Wiederherstellen fehlgeschlagen. Bitte versuche es erneut.';

  @override
  String get restoreTitle => 'Diese Sicherung wiederherstellen?';

  @override
  String restoreBody(String when, String parties, String interactions) {
    return 'Sicherung vom $when: $parties und $interactions.\n\nSie ersetzt alles in diesem Register. Vorher wird eine Kopie des aktuellen Registers aufbewahrt.';
  }

  @override
  String get restoreAction => 'Ersetzen und wiederherstellen';

  @override
  String get restoring => 'Wird geprüft und wiederhergestellt…';

  @override
  String restored(String parties, String interactions) {
    return 'Wiederhergestellt: $parties und $interactions';
  }

  @override
  String notRestored(String reason) {
    return 'Nicht wiederhergestellt: $reason';
  }

  @override
  String get restoreUnchanged =>
      'Wiederherstellen fehlgeschlagen. Dein Register wurde nicht geändert.';

  @override
  String get notABackup => 'Diese Datei ist keine My Little CRM-Sicherung.';

  @override
  String get backupDamaged =>
      'Diese Sicherungsdatei ist unvollständig oder beschädigt.';

  @override
  String get backupNewer =>
      'Diese Sicherung wurde mit einer neueren Version von My Little CRM erstellt.';

  @override
  String get exportNotice =>
      'Die Datei enthält alle Parteien und Kontakte als lesbares JSON. Sie ist NICHT verschlüsselt: Wer sie öffnen kann, kann deine Daten lesen. Bewahre sie an einem sicheren Ort auf.';

  @override
  String get exportTitle => 'Alles exportieren?';

  @override
  String get exportAction => 'Unverschlüsselte Datei exportieren';

  @override
  String get saveExport => 'Unverschlüsselten Export speichern';

  @override
  String exported(String parties, String interactions) {
    return 'Exportiert: $parties und $interactions (nicht verschlüsselt)';
  }

  @override
  String get exportFailed => 'Export fehlgeschlagen. Bitte versuche es erneut.';

  @override
  String get exportPdfTitle => 'Alles als PDF exportieren?';

  @override
  String get exportPdfAction => 'PDF-Bericht erstellen';

  @override
  String get creatingPdfReport => 'PDF-Bericht wird erstellt…';

  @override
  String get createPdfFailed =>
      'Das PDF konnte nicht erstellt werden. Bitte versuche es erneut.';

  @override
  String get savePdfReport => 'PDF-Bericht speichern';

  @override
  String get savedPdfReport =>
      'PDF-Bericht gespeichert (nicht verschlüsselt, nicht importierbar)';

  @override
  String get savePdfFailed =>
      'Das PDF konnte nicht gespeichert werden. Bitte versuche es erneut.';

  @override
  String get chooseExport => 'Datei aus „Alles exportieren“ auswählen';

  @override
  String get importFailed => 'Import fehlgeschlagen. Bitte versuche es erneut.';

  @override
  String get importTitle => 'Diesen Export importieren?';

  @override
  String importBody(String parties, String interactions) {
    return '$parties und $interactions zu diesem leeren Register hinzufügen?';
  }

  @override
  String get importAction => 'Importieren';

  @override
  String imported(String parties, String interactions) {
    return 'Importiert: $parties und $interactions';
  }

  @override
  String get ledgerNotEmpty =>
      'Importieren geht nur in ein leeres Register. Lösche zuerst die vorhandenen Einträge.';

  @override
  String get invalidJson => 'Diese Datei ist kein gültiges JSON.';

  @override
  String get notAnExport =>
      'Diese Datei ist keine „Alles exportieren“-Datei von My Little CRM.';

  @override
  String get exportNewer =>
      'Dieser Export wurde mit einer neueren Version von My Little CRM erstellt.';

  @override
  String get saveHistory => 'Kommunikationsverlauf speichern';

  @override
  String get pdfUnsupportedText =>
      'Das PDF kann nicht alle Zeichen in diesem Verlauf darstellen. Wähle stattdessen JSON.';

  @override
  String pdfAffected(String names) {
    return 'Betroffen: $names.';
  }

  @override
  String pdfAndMore(String names, int count) {
    return '$names und $count weitere';
  }

  @override
  String pdfTooLong(String name, int pages) {
    return 'Der Verlauf von „$name“ braucht mehr als $pages PDF-Seiten, daher wurde keine Datei gespeichert. Wähle stattdessen JSON.';
  }

  @override
  String get pdfNotice =>
      'Dieses PDF ist ein lesbarer Bericht. Es ist NICHT verschlüsselt: Wer die Datei öffnen kann, kann deine Daten lesen. Es kann nicht importiert werden; das geht nur mit der JSON-Datei aus „Alles exportieren“.';

  @override
  String get pdfReportTitle => 'My Little CRM - Registerbericht';

  @override
  String pdfGenerated(String when) {
    return 'Erstellt: $when';
  }

  @override
  String get pdfContents => 'Inhalt';

  @override
  String get pdfNoInteractions => 'Keine Kontakte erfasst.';

  @override
  String get pdfContact => 'Ansprechperson';

  @override
  String get pdfPhone => 'Telefonnummer';

  @override
  String get pdfEmail => 'E-Mail-Adresse';

  @override
  String get pdfReferences => 'Referenzen';

  @override
  String get pdfCommitment => 'Zusage';

  @override
  String get pdfRecord => 'Eintrag';

  @override
  String get pdfCreated => 'Erfasst';

  @override
  String get reminderChannel => 'Wiedervorlage-Erinnerungen';

  @override
  String get reminderChannelNote =>
      'Erinnerungen, wenn eine Wiedervorlage fällig ist';
}
