// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get cancel => 'Cancel';

  @override
  String get close => 'Close';

  @override
  String get done => 'Done';

  @override
  String get undo => 'Undo';

  @override
  String get undone => 'Undone';

  @override
  String get undoFailed => 'Could not undo. Please try again.';

  @override
  String get retry => 'Retry';

  @override
  String get tryAgain => 'Try again';

  @override
  String get error => 'Error';

  @override
  String get loading => 'Loading';

  @override
  String get openingRecords => 'Opening your records';

  @override
  String get startupFailed =>
      'My Little CRM could not open your records. Nothing has been changed or deleted. Please try again.';

  @override
  String get demoBanner =>
      'Demo Mode: This is a temporary demonstration of My Little CRM. Any changes you make will be discarded when you refresh or close this page.';

  @override
  String get today => 'Today';

  @override
  String get yesterday => 'Yesterday';

  @override
  String get tomorrow => 'Tomorrow';

  @override
  String get methodPhone => 'Phone';

  @override
  String get methodEmail => 'Email';

  @override
  String get methodSms => 'SMS';

  @override
  String get methodLetter => 'Letter';

  @override
  String get methodChat => 'Chat';

  @override
  String get methodOther => 'Other';

  @override
  String get statusOpen => 'Open';

  @override
  String get statusCompleted => 'Completed';

  @override
  String get navInteractions => 'Interactions';

  @override
  String get navFollowUps => 'Follow-ups';

  @override
  String get navParties => 'Parties';

  @override
  String get navSearch => 'Search';

  @override
  String overdueCount(int count) {
    return '$count overdue';
  }

  @override
  String followUpsOverdue(int count) {
    return 'Follow-ups, $count overdue';
  }

  @override
  String get addInteraction => 'Add interaction';

  @override
  String addInteractionShortcut(String keys) {
    return 'Add interaction ($keys)';
  }

  @override
  String get moreOptions => 'More options';

  @override
  String get selectPartyHint => 'Select a party to see its history';

  @override
  String get selectInteractionHint =>
      'Select an interaction to see it in its party history';

  @override
  String get keyboardShortcuts => 'Keyboard shortcuts';

  @override
  String shortcutRange(String first, String last) {
    return '$first to $last';
  }

  @override
  String get shortcutSections => 'Interactions, Follow-ups, Parties, Search';

  @override
  String get shortcutEscape =>
      'Close the editor, clear the search or the selection';

  @override
  String get menuExportJson => 'Export everything (JSON)';

  @override
  String get menuExportJsonNote => 'Not encrypted';

  @override
  String get menuExportJsonLong => 'Export everything (JSON, not encrypted)';

  @override
  String get menuExportPdf => 'Export everything (PDF)';

  @override
  String get menuExportPdfNote =>
      'Readable report · not encrypted or importable';

  @override
  String get menuExportPdfLong => 'Export everything (PDF report)';

  @override
  String get menuImport => 'Import an export';

  @override
  String get menuImportNote => 'Into an empty ledger only';

  @override
  String get menuImportLong => 'Import an export (empty ledger only)';

  @override
  String get menuBackup => 'Back up…';

  @override
  String get menuBackupNote => 'Whole ledger · not encrypted';

  @override
  String get menuBackupLong => 'Back up… (whole ledger, not encrypted)';

  @override
  String get menuRestore => 'Restore from backup…';

  @override
  String get menuRestoreNote => 'Replaces this ledger';

  @override
  String get menuRestoreLong => 'Restore from backup… (replaces this ledger)';

  @override
  String get settings => 'Settings';

  @override
  String get settingsLanguage => 'Language';

  @override
  String get settingsLanguageSystem => 'Same as device';

  @override
  String get settingsAppearance => 'Appearance';

  @override
  String get settingsAppearanceSystem => 'System';

  @override
  String get settingsAppearanceLight => 'Light';

  @override
  String get settingsAppearanceDark => 'Dark';

  @override
  String get settingsReminderDetails => 'Show details in reminders';

  @override
  String get settingsReminderDetailsNote => 'Party name and summary';

  @override
  String get settingsReminderHelp =>
      'Reminders can appear on the lock screen. When this is off, they say only \"Follow-up due\". Reminders already shown keep the text they had.';

  @override
  String get settingsSaveFailed =>
      'Couldn\'t save this setting. It applies until the app closes.';

  @override
  String settingsVersion(String version) {
    return 'Version $version';
  }

  @override
  String get settingsAbout => 'About';

  @override
  String get settingsLegal => 'Legal';

  @override
  String get openSourceLicences => 'Open Source Licences';

  @override
  String get searchLicences => 'Search licences';

  @override
  String get clearSearch => 'Clear search';

  @override
  String get loadingLicences => 'Loading licences';

  @override
  String get loadLicencesFailed =>
      'Could not load the licences. Please try again.';

  @override
  String licenceCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count notices',
      one: '1 notice',
    );
    return '$_temp0';
  }

  @override
  String get contactSupport => 'Contact support';

  @override
  String contactSupportFailed(String email) {
    return 'Couldn\'t open an email app. Write to $email.';
  }

  @override
  String get newInteraction => 'New interaction';

  @override
  String get editInteraction => 'Edit interaction';

  @override
  String get partyField => 'Company or person';

  @override
  String get partyFieldHelp =>
      'Change this to move the interaction to another party';

  @override
  String get partyRequired => 'Enter a company or person';

  @override
  String get summaryField => 'What was discussed?';

  @override
  String get summaryRequired => 'Enter a discussion summary';

  @override
  String get methodField => 'Method';

  @override
  String get contactField => 'Contact name (optional)';

  @override
  String get phoneField => 'Phone number (optional)';

  @override
  String get emailField => 'Email address (optional)';

  @override
  String get referencesField => 'Reference numbers (comma separated)';

  @override
  String get commitmentField => 'Agreement or promise (optional)';

  @override
  String occurredAt(String when) {
    return 'Occurred: $when';
  }

  @override
  String get futureDateHint =>
      'This date is in the future. You can still save it.';

  @override
  String get addFollowUpDate => 'Add follow-up date';

  @override
  String followUpAt(String when) {
    return 'Follow-up: $when';
  }

  @override
  String get changeDueTime => 'Change due time';

  @override
  String get addDueTime => 'Add due time (optional)';

  @override
  String get removeTime => 'Remove time';

  @override
  String get removeFollowUp => 'Remove follow-up';

  @override
  String get followUpBeforeHint =>
      'The follow-up is before the interaction date.';

  @override
  String get noTimeHint => 'Without a time, it is due by the end of that day.';

  @override
  String get completedHint =>
      'This follow-up is completed. Choose a date to reopen it.';

  @override
  String get saveInteraction => 'Save interaction';

  @override
  String get deleteInteraction => 'Delete interaction';

  @override
  String get save => 'Save';

  @override
  String get followUp => 'Follow-up';

  @override
  String get discardTitle => 'Discard changes?';

  @override
  String get discardBody => 'Your changes to this interaction are not saved.';

  @override
  String get keepEditing => 'Keep editing';

  @override
  String get discard => 'Discard';

  @override
  String get saveFailed => 'Could not save. Please try again.';

  @override
  String get interactionGone =>
      'This interaction was deleted, so the change was not saved.';

  @override
  String get deleteInteractionTitle => 'Delete this interaction?';

  @override
  String get deleteInteractionBody =>
      'It will be removed from the party history and from search.';

  @override
  String get delete => 'Delete';

  @override
  String get interactionDeleted => 'Interaction deleted';

  @override
  String get restoreInteractionFailed => 'Could not restore the interaction.';

  @override
  String get deleteFailed => 'Could not delete. Please try again.';

  @override
  String get attachments => 'Attachments';

  @override
  String get attachFile => 'Attach files';

  @override
  String attachmentTooLarge(String name) {
    return '$name is larger than 25 MB, so it was not attached.';
  }

  @override
  String get attachFailed => 'Could not attach the file. Please try again.';

  @override
  String attachmentOpen(String name) {
    return 'Open $name';
  }

  @override
  String attachmentOpenFailed(String name) {
    return 'Could not open $name. Try saving a copy instead.';
  }

  @override
  String attachmentSaveCopy(String name) {
    return 'Save a copy of $name';
  }

  @override
  String attachmentSaved(String name) {
    return 'Saved a copy of $name';
  }

  @override
  String get attachmentSaveFailed =>
      'Could not save the file. Please try again.';

  @override
  String attachmentRemove(String name) {
    return 'Remove $name';
  }

  @override
  String attachmentCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count attachments',
      one: '1 attachment',
    );
    return '$_temp0';
  }

  @override
  String get attachmentMissing => 'An attached file is no longer available.';

  @override
  String get exportNoAttachments =>
      'Attached files are not included. Use \"Back up…\" to keep them.';

  @override
  String interactionCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count interactions',
      one: '1 interaction',
    );
    return '$_temp0';
  }

  @override
  String partyCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count parties',
      one: '1 party',
    );
    return '$_temp0';
  }

  @override
  String get loadingInteractions => 'Loading interactions';

  @override
  String get loadInteractionsFailed =>
      'Could not load interactions. Please try again.';

  @override
  String get noInteractionsYet => 'No interactions yet';

  @override
  String get noInteractionsYetBody =>
      'Record a call, email or visit, with any promise or follow-up that came out of it.';

  @override
  String get loadMoreFailed => 'Couldn\'t load more';

  @override
  String get loadingMoreInteractions => 'Loading more interactions';

  @override
  String followUpCompletedDue(String when) {
    return 'Follow-up completed (due $when)';
  }

  @override
  String followUpOverdueDue(String when) {
    return 'Follow-up overdue (was due $when)';
  }

  @override
  String followUpDue(String when) {
    return 'Follow-up due $when';
  }

  @override
  String get overdue => 'Overdue';

  @override
  String get dueToday => 'Due today';

  @override
  String get upcoming => 'Upcoming';

  @override
  String sectionCount(String section, int count) {
    return '$section ($count)';
  }

  @override
  String overdueWasDue(String when) {
    return 'Overdue · was due $when';
  }

  @override
  String dueAt(String when) {
    return 'Due $when';
  }

  @override
  String completedWasDue(String when) {
    return 'Completed · was due $when';
  }

  @override
  String get completeFollowUp => 'Complete follow-up';

  @override
  String get reopenFollowUp => 'Reopen follow-up';

  @override
  String get completeFailed =>
      'Could not complete follow-up. Please try again.';

  @override
  String get reopenFailed => 'Could not reopen follow-up. Please try again.';

  @override
  String completedSummary(String summary) {
    return 'Completed: $summary';
  }

  @override
  String get followUpConflict =>
      'This follow-up was changed or deleted in the meantime. Nothing was changed.';

  @override
  String get loadFollowUpsFailed =>
      'Could not load follow-ups. Please try again.';

  @override
  String get loadingFollowUps => 'Loading follow-ups';

  @override
  String get noFollowUps => 'No outstanding follow-ups';

  @override
  String get noFollowUpsBody =>
      'You\'re all caught up. Follow-ups you add to an interaction appear here, grouped by when they are due.';

  @override
  String get unknownParty => 'Unknown party';

  @override
  String recentlyCompleted(int count) {
    return 'Recently completed ($count)';
  }

  @override
  String get filterParties => 'Filter parties';

  @override
  String get clearFilter => 'Clear filter';

  @override
  String get loadPartiesFailed => 'Could not load parties. Please try again.';

  @override
  String get loadingParties => 'Loading parties';

  @override
  String get noPartiesYet => 'No parties yet';

  @override
  String get noPartiesYetBody =>
      'A party is a company or person you deal with. It appears here when you record an interaction with it.';

  @override
  String noPartiesMatch(String filter) {
    return 'No parties match \"$filter\".';
  }

  @override
  String lastContact(String when) {
    return 'Last contact $when';
  }

  @override
  String get noInteractions => 'No interactions';

  @override
  String deleteNamed(String name) {
    return 'Delete $name';
  }

  @override
  String deletePartyTitle(String name) {
    return 'Delete \"$name\"?';
  }

  @override
  String get deleteEmptyPartyBody =>
      'This party has no interactions. This cannot be undone.';

  @override
  String get deleteParty => 'Delete party';

  @override
  String partyKept(String name) {
    return '$name has interactions now, so it was kept.';
  }

  @override
  String deletedNamed(String name) {
    return 'Deleted $name';
  }

  @override
  String get deletePartyEmptyUndo =>
      'This party has no interactions. You can undo this for a few seconds.';

  @override
  String deletePartyUndo(String interactions) {
    return 'This also deletes $interactions. You can undo this for a few seconds.';
  }

  @override
  String deletePartyAnd(String count) {
    return 'Delete party and $count';
  }

  @override
  String get rename => 'Rename';

  @override
  String get renameParty => 'Rename party';

  @override
  String renamedTo(String name) {
    return 'Renamed to $name';
  }

  @override
  String get renameFailed => 'Could not rename. Please try again.';

  @override
  String partyExistsTitle(String name) {
    return '\"$name\" already exists';
  }

  @override
  String partyExistsBody(String source, String target) {
    return 'Merge \"$source\" into \"$target\" instead? All of its interactions will move there.';
  }

  @override
  String get merge => 'Merge';

  @override
  String get mergeInto => 'Merge into another party';

  @override
  String get noMergeTarget => 'There is no other party to merge into.';

  @override
  String get mergeFailed => 'Could not merge. Please try again.';

  @override
  String mergeTitle(String target) {
    return 'Merge into \"$target\"?';
  }

  @override
  String mergeBody(String interactions, String source, String target) {
    return '$interactions will move from \"$source\" to \"$target\", and \"$source\" will be removed.';
  }

  @override
  String mergedInto(String name) {
    return 'Merged into $name';
  }

  @override
  String mergePickTitle(String name) {
    return 'Merge \"$name\" into…';
  }

  @override
  String get findParty => 'Find a party';

  @override
  String get partyActions => 'Party actions';

  @override
  String get exportHistory => 'Export history';

  @override
  String exportFormat(String format) {
    return 'Export $format';
  }

  @override
  String get creatingPdf => 'Creating PDF…';

  @override
  String get historyExported => 'History exported';

  @override
  String get exportHistoryFailed =>
      'Could not export history. Please try again.';

  @override
  String get loadHistoryFailed => 'Could not load history. Please try again.';

  @override
  String get loadingHistory => 'Loading history';

  @override
  String get emptyHistory => 'No interactions with this party';

  @override
  String get emptyHistoryBody =>
      'Interactions recorded with this party, or moved to it, appear here.';

  @override
  String get edit => 'Edit';

  @override
  String undoNameClash(String name) {
    return 'Can\'t undo: a party named \"$name\" exists now.';
  }

  @override
  String get undoChanged =>
      'Can\'t undo: some of these records have changed since.';

  @override
  String get searchField => 'Search conversations';

  @override
  String get searching => 'Searching';

  @override
  String get searchTitle => 'Search your records';

  @override
  String get searchBody =>
      'Search by party, contact, summary or reference number.';

  @override
  String get searchCleared => 'Search cleared. Type to search again.';

  @override
  String get noMatches => 'No matches';

  @override
  String noMatchesBody(String query) {
    return 'Nothing matches \"$query\". Check the spelling or try fewer words.';
  }

  @override
  String get searchFailed => 'Could not search. Please try again.';

  @override
  String get searchMoreFailed => 'Could not load more results.';

  @override
  String get loadingMoreResults => 'Loading more results';

  @override
  String get reminderTitle => 'Follow-up due';

  @override
  String get reminderBody => 'Open My Little CRM to see details.';

  @override
  String get reminderGone => 'That follow-up no longer exists.';

  @override
  String get remindersOff =>
      'Reminders are off. Allow notifications to be reminded when follow-ups are due. If you have turned them off, turn them on again in Settings.';

  @override
  String get notNow => 'Not now';

  @override
  String get allowNotifications => 'Allow notifications';

  @override
  String get backupUnavailable =>
      'Backup and restore are not available in the demo.';

  @override
  String get backupNotice =>
      'The backup holds your whole ledger. It is NOT encrypted: anyone who can open the file can read your records. Keep it somewhere you trust.';

  @override
  String get backupTitle => 'Back up everything?';

  @override
  String get backupAction => 'Create unencrypted backup';

  @override
  String get creatingBackup => 'Creating backup…';

  @override
  String get saveBackup => 'Save backup';

  @override
  String get backupSaved => 'Backup saved (not encrypted)';

  @override
  String get backupFailed => 'Could not create the backup. Please try again.';

  @override
  String get chooseBackup => 'Choose a My Little CRM backup';

  @override
  String get restoreFailed => 'Could not restore. Please try again.';

  @override
  String get restoreTitle => 'Restore this backup?';

  @override
  String restoreBody(String when, String parties, String interactions) {
    return 'Backup from $when: $parties and $interactions.\n\nIt replaces everything in this ledger. The current ledger is kept as a copy beside it first.';
  }

  @override
  String get restoreAction => 'Replace and restore';

  @override
  String get restoring => 'Checking and restoring…';

  @override
  String restored(String parties, String interactions) {
    return 'Restored $parties and $interactions';
  }

  @override
  String notRestored(String reason) {
    return 'Not restored: $reason';
  }

  @override
  String get restoreUnchanged =>
      'Could not restore. Your ledger was not changed.';

  @override
  String get notABackup => 'This file is not a My Little CRM backup.';

  @override
  String get backupDamaged => 'This backup file is incomplete or damaged.';

  @override
  String get backupNewer =>
      'This backup was made by a newer version of My Little CRM.';

  @override
  String get exportNotice =>
      'The file contains every party and interaction as plain, readable JSON. It is NOT encrypted: anyone who can open the file can read your records. Keep it somewhere you trust.';

  @override
  String get exportTitle => 'Export everything?';

  @override
  String get exportAction => 'Export unencrypted file';

  @override
  String get saveExport => 'Save unencrypted export';

  @override
  String exported(String parties, String interactions) {
    return 'Exported $parties and $interactions (not encrypted)';
  }

  @override
  String get exportFailed => 'Could not export. Please try again.';

  @override
  String get exportPdfTitle => 'Export everything as PDF?';

  @override
  String get exportPdfAction => 'Create PDF report';

  @override
  String get creatingPdfReport => 'Creating PDF report…';

  @override
  String get createPdfFailed => 'Could not create the PDF. Please try again.';

  @override
  String get savePdfReport => 'Save PDF report';

  @override
  String get savedPdfReport =>
      'Saved PDF report (not encrypted, not importable)';

  @override
  String get savePdfFailed => 'Could not save the PDF. Please try again.';

  @override
  String get chooseExport => 'Choose an \"Export everything\" file';

  @override
  String get importFailed => 'Could not import. Please try again.';

  @override
  String get importTitle => 'Import this export?';

  @override
  String importBody(String parties, String interactions) {
    return 'Add $parties and $interactions to this empty ledger?';
  }

  @override
  String get importAction => 'Import';

  @override
  String imported(String parties, String interactions) {
    return 'Imported $parties and $interactions';
  }

  @override
  String get ledgerNotEmpty =>
      'Import only works on an empty ledger. Delete existing records first.';

  @override
  String get invalidJson => 'This file is not valid JSON.';

  @override
  String get notAnExport =>
      'This file is not a My Little CRM \"Export everything\" file.';

  @override
  String get exportNewer =>
      'This export was made by a newer version of My Little CRM.';

  @override
  String get saveHistory => 'Save communication history';

  @override
  String get pdfUnsupportedText =>
      'PDF export cannot safely display every character in this history. Choose JSON instead.';

  @override
  String pdfAffected(String names) {
    return 'Affected: $names.';
  }

  @override
  String pdfAndMore(String names, int count) {
    return '$names and $count more';
  }

  @override
  String pdfTooLong(String name, int pages) {
    return 'The history of \"$name\" needs more than $pages PDF pages, so no file was saved. Choose JSON instead.';
  }

  @override
  String get pdfNotice =>
      'This PDF is a readable report. It is NOT encrypted: anyone who can open the file can read your records. It cannot be imported; only the JSON \"Export everything\" file can be imported.';

  @override
  String get pdfReportTitle => 'My Little CRM - ledger report';

  @override
  String pdfGenerated(String when) {
    return 'Generated $when';
  }

  @override
  String get pdfContents => 'Contents';

  @override
  String get pdfNoInteractions => 'No interactions recorded.';

  @override
  String get pdfContact => 'Contact';

  @override
  String get pdfPhone => 'Phone number';

  @override
  String get pdfEmail => 'Email address';

  @override
  String get pdfReferences => 'References';

  @override
  String get pdfCommitment => 'Commitment';

  @override
  String get pdfRecord => 'Record';

  @override
  String get pdfCreated => 'Created';

  @override
  String get reminderChannel => 'Follow-up reminders';

  @override
  String get reminderChannelNote => 'Reminders when a follow-up is due';
}
