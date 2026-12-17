import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_de.dart';
import 'app_localizations_en.dart';
import 'app_localizations_es.dart';
import 'app_localizations_fr.dart';
import 'app_localizations_it.dart';
import 'app_localizations_ko.dart';
import 'app_localizations_pt.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('de'),
    Locale('es'),
    Locale('fr'),
    Locale('it'),
    Locale('ko'),
    Locale('pt'),
  ];

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// No description provided for @done.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get done;

  /// No description provided for @undo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get undo;

  /// No description provided for @undone.
  ///
  /// In en, this message translates to:
  /// **'Undone'**
  String get undone;

  /// No description provided for @undoFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not undo. Please try again.'**
  String get undoFailed;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retry;

  /// No description provided for @tryAgain.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get tryAgain;

  /// No description provided for @error.
  ///
  /// In en, this message translates to:
  /// **'Error'**
  String get error;

  /// No description provided for @loading.
  ///
  /// In en, this message translates to:
  /// **'Loading'**
  String get loading;

  /// No description provided for @openingRecords.
  ///
  /// In en, this message translates to:
  /// **'Opening your records'**
  String get openingRecords;

  /// No description provided for @startupFailed.
  ///
  /// In en, this message translates to:
  /// **'My Little CRM could not open your records. Nothing has been changed or deleted. Please try again.'**
  String get startupFailed;

  /// No description provided for @demoBanner.
  ///
  /// In en, this message translates to:
  /// **'Demo Mode: This is a temporary demonstration of My Little CRM. Any changes you make will be discarded when you refresh or close this page.'**
  String get demoBanner;

  /// No description provided for @today.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get today;

  /// No description provided for @yesterday.
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get yesterday;

  /// No description provided for @tomorrow.
  ///
  /// In en, this message translates to:
  /// **'Tomorrow'**
  String get tomorrow;

  /// No description provided for @methodPhone.
  ///
  /// In en, this message translates to:
  /// **'Phone'**
  String get methodPhone;

  /// No description provided for @methodEmail.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get methodEmail;

  /// No description provided for @methodSms.
  ///
  /// In en, this message translates to:
  /// **'SMS'**
  String get methodSms;

  /// No description provided for @methodLetter.
  ///
  /// In en, this message translates to:
  /// **'Letter'**
  String get methodLetter;

  /// No description provided for @methodChat.
  ///
  /// In en, this message translates to:
  /// **'Chat'**
  String get methodChat;

  /// No description provided for @methodOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get methodOther;

  /// No description provided for @statusOpen.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get statusOpen;

  /// No description provided for @statusCompleted.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get statusCompleted;

  /// No description provided for @navInteractions.
  ///
  /// In en, this message translates to:
  /// **'Interactions'**
  String get navInteractions;

  /// No description provided for @navFollowUps.
  ///
  /// In en, this message translates to:
  /// **'Follow-ups'**
  String get navFollowUps;

  /// No description provided for @navParties.
  ///
  /// In en, this message translates to:
  /// **'Parties'**
  String get navParties;

  /// No description provided for @navSearch.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get navSearch;

  /// No description provided for @overdueCount.
  ///
  /// In en, this message translates to:
  /// **'{count} overdue'**
  String overdueCount(int count);

  /// No description provided for @followUpsOverdue.
  ///
  /// In en, this message translates to:
  /// **'Follow-ups, {count} overdue'**
  String followUpsOverdue(int count);

  /// No description provided for @addInteraction.
  ///
  /// In en, this message translates to:
  /// **'Add interaction'**
  String get addInteraction;

  /// No description provided for @addInteractionShortcut.
  ///
  /// In en, this message translates to:
  /// **'Add interaction ({keys})'**
  String addInteractionShortcut(String keys);

  /// No description provided for @moreOptions.
  ///
  /// In en, this message translates to:
  /// **'More options'**
  String get moreOptions;

  /// No description provided for @selectPartyHint.
  ///
  /// In en, this message translates to:
  /// **'Select a party to see its history'**
  String get selectPartyHint;

  /// No description provided for @selectInteractionHint.
  ///
  /// In en, this message translates to:
  /// **'Select an interaction to see it in its party history'**
  String get selectInteractionHint;

  /// No description provided for @keyboardShortcuts.
  ///
  /// In en, this message translates to:
  /// **'Keyboard shortcuts'**
  String get keyboardShortcuts;

  /// No description provided for @shortcutRange.
  ///
  /// In en, this message translates to:
  /// **'{first} to {last}'**
  String shortcutRange(String first, String last);

  /// No description provided for @shortcutSections.
  ///
  /// In en, this message translates to:
  /// **'Interactions, Follow-ups, Parties, Search'**
  String get shortcutSections;

  /// No description provided for @shortcutEscape.
  ///
  /// In en, this message translates to:
  /// **'Close the editor, clear the search or the selection'**
  String get shortcutEscape;

  /// No description provided for @menuExportJson.
  ///
  /// In en, this message translates to:
  /// **'Export everything (JSON)'**
  String get menuExportJson;

  /// No description provided for @menuExportJsonNote.
  ///
  /// In en, this message translates to:
  /// **'Not encrypted'**
  String get menuExportJsonNote;

  /// No description provided for @menuExportJsonLong.
  ///
  /// In en, this message translates to:
  /// **'Export everything (JSON, not encrypted)'**
  String get menuExportJsonLong;

  /// No description provided for @menuExportPdf.
  ///
  /// In en, this message translates to:
  /// **'Export everything (PDF)'**
  String get menuExportPdf;

  /// No description provided for @menuExportPdfNote.
  ///
  /// In en, this message translates to:
  /// **'Readable report · not encrypted or importable'**
  String get menuExportPdfNote;

  /// No description provided for @menuExportPdfLong.
  ///
  /// In en, this message translates to:
  /// **'Export everything (PDF report)'**
  String get menuExportPdfLong;

  /// No description provided for @menuImport.
  ///
  /// In en, this message translates to:
  /// **'Import an export'**
  String get menuImport;

  /// No description provided for @menuImportNote.
  ///
  /// In en, this message translates to:
  /// **'Into an empty ledger only'**
  String get menuImportNote;

  /// No description provided for @menuImportLong.
  ///
  /// In en, this message translates to:
  /// **'Import an export (empty ledger only)'**
  String get menuImportLong;

  /// No description provided for @menuBackup.
  ///
  /// In en, this message translates to:
  /// **'Back up…'**
  String get menuBackup;

  /// No description provided for @menuBackupNote.
  ///
  /// In en, this message translates to:
  /// **'Whole ledger · not encrypted'**
  String get menuBackupNote;

  /// No description provided for @menuBackupLong.
  ///
  /// In en, this message translates to:
  /// **'Back up… (whole ledger, not encrypted)'**
  String get menuBackupLong;

  /// No description provided for @menuRestore.
  ///
  /// In en, this message translates to:
  /// **'Restore from backup…'**
  String get menuRestore;

  /// No description provided for @menuRestoreNote.
  ///
  /// In en, this message translates to:
  /// **'Replaces this ledger'**
  String get menuRestoreNote;

  /// No description provided for @menuRestoreLong.
  ///
  /// In en, this message translates to:
  /// **'Restore from backup… (replaces this ledger)'**
  String get menuRestoreLong;

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// No description provided for @settingsLanguage.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get settingsLanguage;

  /// No description provided for @settingsLanguageSystem.
  ///
  /// In en, this message translates to:
  /// **'Same as device'**
  String get settingsLanguageSystem;

  /// No description provided for @settingsAppearance.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get settingsAppearance;

  /// No description provided for @settingsAppearanceSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get settingsAppearanceSystem;

  /// No description provided for @settingsAppearanceLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get settingsAppearanceLight;

  /// No description provided for @settingsAppearanceDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get settingsAppearanceDark;

  /// No description provided for @settingsReminderDetails.
  ///
  /// In en, this message translates to:
  /// **'Show details in reminders'**
  String get settingsReminderDetails;

  /// No description provided for @settingsReminderDetailsNote.
  ///
  /// In en, this message translates to:
  /// **'Party name and summary'**
  String get settingsReminderDetailsNote;

  /// No description provided for @settingsReminderHelp.
  ///
  /// In en, this message translates to:
  /// **'Reminders can appear on the lock screen. When this is off, they say only \"Follow-up due\". Reminders already shown keep the text they had.'**
  String get settingsReminderHelp;

  /// No description provided for @settingsSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t save this setting. It applies until the app closes.'**
  String get settingsSaveFailed;

  /// No description provided for @settingsVersion.
  ///
  /// In en, this message translates to:
  /// **'Version {version}'**
  String settingsVersion(String version);

  /// No description provided for @settingsAbout.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get settingsAbout;

  /// No description provided for @settingsLegal.
  ///
  /// In en, this message translates to:
  /// **'Legal'**
  String get settingsLegal;

  /// No description provided for @openSourceLicences.
  ///
  /// In en, this message translates to:
  /// **'Open Source Licences'**
  String get openSourceLicences;

  /// No description provided for @searchLicences.
  ///
  /// In en, this message translates to:
  /// **'Search licences'**
  String get searchLicences;

  /// No description provided for @clearSearch.
  ///
  /// In en, this message translates to:
  /// **'Clear search'**
  String get clearSearch;

  /// No description provided for @loadingLicences.
  ///
  /// In en, this message translates to:
  /// **'Loading licences'**
  String get loadingLicences;

  /// No description provided for @loadLicencesFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load the licences. Please try again.'**
  String get loadLicencesFailed;

  /// No description provided for @licenceCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 notice} other{{count} notices}}'**
  String licenceCount(int count);

  /// No description provided for @contactSupport.
  ///
  /// In en, this message translates to:
  /// **'Contact support'**
  String get contactSupport;

  /// No description provided for @contactSupportFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t open an email app. Write to {email}.'**
  String contactSupportFailed(String email);

  /// No description provided for @newInteraction.
  ///
  /// In en, this message translates to:
  /// **'New interaction'**
  String get newInteraction;

  /// No description provided for @editInteraction.
  ///
  /// In en, this message translates to:
  /// **'Edit interaction'**
  String get editInteraction;

  /// No description provided for @partyField.
  ///
  /// In en, this message translates to:
  /// **'Company or person'**
  String get partyField;

  /// No description provided for @partyFieldHelp.
  ///
  /// In en, this message translates to:
  /// **'Change this to move the interaction to another party'**
  String get partyFieldHelp;

  /// No description provided for @partyRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter a company or person'**
  String get partyRequired;

  /// No description provided for @summaryField.
  ///
  /// In en, this message translates to:
  /// **'What was discussed?'**
  String get summaryField;

  /// No description provided for @summaryRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter a discussion summary'**
  String get summaryRequired;

  /// No description provided for @methodField.
  ///
  /// In en, this message translates to:
  /// **'Method'**
  String get methodField;

  /// No description provided for @contactField.
  ///
  /// In en, this message translates to:
  /// **'Contact name (optional)'**
  String get contactField;

  /// No description provided for @phoneField.
  ///
  /// In en, this message translates to:
  /// **'Phone number (optional)'**
  String get phoneField;

  /// No description provided for @emailField.
  ///
  /// In en, this message translates to:
  /// **'Email address (optional)'**
  String get emailField;

  /// No description provided for @referencesField.
  ///
  /// In en, this message translates to:
  /// **'Reference numbers (comma separated)'**
  String get referencesField;

  /// No description provided for @commitmentField.
  ///
  /// In en, this message translates to:
  /// **'Agreement or promise (optional)'**
  String get commitmentField;

  /// No description provided for @occurredAt.
  ///
  /// In en, this message translates to:
  /// **'Occurred: {when}'**
  String occurredAt(String when);

  /// No description provided for @futureDateHint.
  ///
  /// In en, this message translates to:
  /// **'This date is in the future. You can still save it.'**
  String get futureDateHint;

  /// No description provided for @addFollowUpDate.
  ///
  /// In en, this message translates to:
  /// **'Add follow-up date'**
  String get addFollowUpDate;

  /// No description provided for @followUpAt.
  ///
  /// In en, this message translates to:
  /// **'Follow-up: {when}'**
  String followUpAt(String when);

  /// No description provided for @changeDueTime.
  ///
  /// In en, this message translates to:
  /// **'Change due time'**
  String get changeDueTime;

  /// No description provided for @addDueTime.
  ///
  /// In en, this message translates to:
  /// **'Add due time (optional)'**
  String get addDueTime;

  /// No description provided for @removeTime.
  ///
  /// In en, this message translates to:
  /// **'Remove time'**
  String get removeTime;

  /// No description provided for @removeFollowUp.
  ///
  /// In en, this message translates to:
  /// **'Remove follow-up'**
  String get removeFollowUp;

  /// No description provided for @followUpBeforeHint.
  ///
  /// In en, this message translates to:
  /// **'The follow-up is before the interaction date.'**
  String get followUpBeforeHint;

  /// No description provided for @noTimeHint.
  ///
  /// In en, this message translates to:
  /// **'Without a time, it is due by the end of that day.'**
  String get noTimeHint;

  /// No description provided for @completedHint.
  ///
  /// In en, this message translates to:
  /// **'This follow-up is completed. Choose a date to reopen it.'**
  String get completedHint;

  /// No description provided for @saveInteraction.
  ///
  /// In en, this message translates to:
  /// **'Save interaction'**
  String get saveInteraction;

  /// No description provided for @deleteInteraction.
  ///
  /// In en, this message translates to:
  /// **'Delete interaction'**
  String get deleteInteraction;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @followUp.
  ///
  /// In en, this message translates to:
  /// **'Follow-up'**
  String get followUp;

  /// No description provided for @discardTitle.
  ///
  /// In en, this message translates to:
  /// **'Discard changes?'**
  String get discardTitle;

  /// No description provided for @discardBody.
  ///
  /// In en, this message translates to:
  /// **'Your changes to this interaction are not saved.'**
  String get discardBody;

  /// No description provided for @keepEditing.
  ///
  /// In en, this message translates to:
  /// **'Keep editing'**
  String get keepEditing;

  /// No description provided for @discard.
  ///
  /// In en, this message translates to:
  /// **'Discard'**
  String get discard;

  /// No description provided for @saveFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not save. Please try again.'**
  String get saveFailed;

  /// No description provided for @interactionGone.
  ///
  /// In en, this message translates to:
  /// **'This interaction was deleted, so the change was not saved.'**
  String get interactionGone;

  /// No description provided for @deleteInteractionTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete this interaction?'**
  String get deleteInteractionTitle;

  /// No description provided for @deleteInteractionBody.
  ///
  /// In en, this message translates to:
  /// **'It will be removed from the party history and from search.'**
  String get deleteInteractionBody;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @interactionDeleted.
  ///
  /// In en, this message translates to:
  /// **'Interaction deleted'**
  String get interactionDeleted;

  /// No description provided for @restoreInteractionFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not restore the interaction.'**
  String get restoreInteractionFailed;

  /// No description provided for @deleteFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not delete. Please try again.'**
  String get deleteFailed;

  /// No description provided for @attachments.
  ///
  /// In en, this message translates to:
  /// **'Attachments'**
  String get attachments;

  /// No description provided for @attachFile.
  ///
  /// In en, this message translates to:
  /// **'Attach files'**
  String get attachFile;

  /// No description provided for @attachmentTooLarge.
  ///
  /// In en, this message translates to:
  /// **'{name} is larger than 25 MB, so it was not attached.'**
  String attachmentTooLarge(String name);

  /// No description provided for @attachFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not attach the file. Please try again.'**
  String get attachFailed;

  /// No description provided for @attachmentOpen.
  ///
  /// In en, this message translates to:
  /// **'Open {name}'**
  String attachmentOpen(String name);

  /// No description provided for @attachmentOpenFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not open {name}. Try saving a copy instead.'**
  String attachmentOpenFailed(String name);

  /// No description provided for @attachmentSaveCopy.
  ///
  /// In en, this message translates to:
  /// **'Save a copy of {name}'**
  String attachmentSaveCopy(String name);

  /// No description provided for @attachmentSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved a copy of {name}'**
  String attachmentSaved(String name);

  /// No description provided for @attachmentSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not save the file. Please try again.'**
  String get attachmentSaveFailed;

  /// No description provided for @attachmentRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove {name}'**
  String attachmentRemove(String name);

  /// No description provided for @attachmentCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 attachment} other{{count} attachments}}'**
  String attachmentCount(int count);

  /// No description provided for @attachmentMissing.
  ///
  /// In en, this message translates to:
  /// **'An attached file is no longer available.'**
  String get attachmentMissing;

  /// No description provided for @exportNoAttachments.
  ///
  /// In en, this message translates to:
  /// **'Attached files are not included. Use \"Back up…\" to keep them.'**
  String get exportNoAttachments;

  /// No description provided for @interactionCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 interaction} other{{count} interactions}}'**
  String interactionCount(int count);

  /// No description provided for @partyCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 party} other{{count} parties}}'**
  String partyCount(int count);

  /// No description provided for @loadingInteractions.
  ///
  /// In en, this message translates to:
  /// **'Loading interactions'**
  String get loadingInteractions;

  /// No description provided for @loadInteractionsFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load interactions. Please try again.'**
  String get loadInteractionsFailed;

  /// No description provided for @noInteractionsYet.
  ///
  /// In en, this message translates to:
  /// **'No interactions yet'**
  String get noInteractionsYet;

  /// No description provided for @noInteractionsYetBody.
  ///
  /// In en, this message translates to:
  /// **'Record a call, email or visit, with any promise or follow-up that came out of it.'**
  String get noInteractionsYetBody;

  /// No description provided for @loadMoreFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load more'**
  String get loadMoreFailed;

  /// No description provided for @loadingMoreInteractions.
  ///
  /// In en, this message translates to:
  /// **'Loading more interactions'**
  String get loadingMoreInteractions;

  /// No description provided for @followUpCompletedDue.
  ///
  /// In en, this message translates to:
  /// **'Follow-up completed (due {when})'**
  String followUpCompletedDue(String when);

  /// No description provided for @followUpOverdueDue.
  ///
  /// In en, this message translates to:
  /// **'Follow-up overdue (was due {when})'**
  String followUpOverdueDue(String when);

  /// No description provided for @followUpDue.
  ///
  /// In en, this message translates to:
  /// **'Follow-up due {when}'**
  String followUpDue(String when);

  /// No description provided for @overdue.
  ///
  /// In en, this message translates to:
  /// **'Overdue'**
  String get overdue;

  /// No description provided for @dueToday.
  ///
  /// In en, this message translates to:
  /// **'Due today'**
  String get dueToday;

  /// No description provided for @upcoming.
  ///
  /// In en, this message translates to:
  /// **'Upcoming'**
  String get upcoming;

  /// No description provided for @sectionCount.
  ///
  /// In en, this message translates to:
  /// **'{section} ({count})'**
  String sectionCount(String section, int count);

  /// No description provided for @overdueWasDue.
  ///
  /// In en, this message translates to:
  /// **'Overdue · was due {when}'**
  String overdueWasDue(String when);

  /// No description provided for @dueAt.
  ///
  /// In en, this message translates to:
  /// **'Due {when}'**
  String dueAt(String when);

  /// No description provided for @completedWasDue.
  ///
  /// In en, this message translates to:
  /// **'Completed · was due {when}'**
  String completedWasDue(String when);

  /// No description provided for @completeFollowUp.
  ///
  /// In en, this message translates to:
  /// **'Complete follow-up'**
  String get completeFollowUp;

  /// No description provided for @reopenFollowUp.
  ///
  /// In en, this message translates to:
  /// **'Reopen follow-up'**
  String get reopenFollowUp;

  /// No description provided for @completeFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not complete follow-up. Please try again.'**
  String get completeFailed;

  /// No description provided for @reopenFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not reopen follow-up. Please try again.'**
  String get reopenFailed;

  /// No description provided for @completedSummary.
  ///
  /// In en, this message translates to:
  /// **'Completed: {summary}'**
  String completedSummary(String summary);

  /// No description provided for @followUpConflict.
  ///
  /// In en, this message translates to:
  /// **'This follow-up was changed or deleted in the meantime. Nothing was changed.'**
  String get followUpConflict;

  /// No description provided for @loadFollowUpsFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load follow-ups. Please try again.'**
  String get loadFollowUpsFailed;

  /// No description provided for @loadingFollowUps.
  ///
  /// In en, this message translates to:
  /// **'Loading follow-ups'**
  String get loadingFollowUps;

  /// No description provided for @noFollowUps.
  ///
  /// In en, this message translates to:
  /// **'No outstanding follow-ups'**
  String get noFollowUps;

  /// No description provided for @noFollowUpsBody.
  ///
  /// In en, this message translates to:
  /// **'You\'re all caught up. Follow-ups you add to an interaction appear here, grouped by when they are due.'**
  String get noFollowUpsBody;

  /// No description provided for @unknownParty.
  ///
  /// In en, this message translates to:
  /// **'Unknown party'**
  String get unknownParty;

  /// No description provided for @recentlyCompleted.
  ///
  /// In en, this message translates to:
  /// **'Recently completed ({count})'**
  String recentlyCompleted(int count);

  /// No description provided for @filterParties.
  ///
  /// In en, this message translates to:
  /// **'Filter parties'**
  String get filterParties;

  /// No description provided for @clearFilter.
  ///
  /// In en, this message translates to:
  /// **'Clear filter'**
  String get clearFilter;

  /// No description provided for @loadPartiesFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load parties. Please try again.'**
  String get loadPartiesFailed;

  /// No description provided for @loadingParties.
  ///
  /// In en, this message translates to:
  /// **'Loading parties'**
  String get loadingParties;

  /// No description provided for @noPartiesYet.
  ///
  /// In en, this message translates to:
  /// **'No parties yet'**
  String get noPartiesYet;

  /// No description provided for @noPartiesYetBody.
  ///
  /// In en, this message translates to:
  /// **'A party is a company or person you deal with. It appears here when you record an interaction with it.'**
  String get noPartiesYetBody;

  /// No description provided for @noPartiesMatch.
  ///
  /// In en, this message translates to:
  /// **'No parties match \"{filter}\".'**
  String noPartiesMatch(String filter);

  /// No description provided for @lastContact.
  ///
  /// In en, this message translates to:
  /// **'Last contact {when}'**
  String lastContact(String when);

  /// No description provided for @noInteractions.
  ///
  /// In en, this message translates to:
  /// **'No interactions'**
  String get noInteractions;

  /// No description provided for @deleteNamed.
  ///
  /// In en, this message translates to:
  /// **'Delete {name}'**
  String deleteNamed(String name);

  /// No description provided for @deletePartyTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete \"{name}\"?'**
  String deletePartyTitle(String name);

  /// No description provided for @deleteEmptyPartyBody.
  ///
  /// In en, this message translates to:
  /// **'This party has no interactions. This cannot be undone.'**
  String get deleteEmptyPartyBody;

  /// No description provided for @deleteParty.
  ///
  /// In en, this message translates to:
  /// **'Delete party'**
  String get deleteParty;

  /// No description provided for @partyKept.
  ///
  /// In en, this message translates to:
  /// **'{name} has interactions now, so it was kept.'**
  String partyKept(String name);

  /// No description provided for @deletedNamed.
  ///
  /// In en, this message translates to:
  /// **'Deleted {name}'**
  String deletedNamed(String name);

  /// No description provided for @deletePartyEmptyUndo.
  ///
  /// In en, this message translates to:
  /// **'This party has no interactions. You can undo this for a few seconds.'**
  String get deletePartyEmptyUndo;

  /// No description provided for @deletePartyUndo.
  ///
  /// In en, this message translates to:
  /// **'This also deletes {interactions}. You can undo this for a few seconds.'**
  String deletePartyUndo(String interactions);

  /// No description provided for @deletePartyAnd.
  ///
  /// In en, this message translates to:
  /// **'Delete party and {count}'**
  String deletePartyAnd(String count);

  /// No description provided for @rename.
  ///
  /// In en, this message translates to:
  /// **'Rename'**
  String get rename;

  /// No description provided for @renameParty.
  ///
  /// In en, this message translates to:
  /// **'Rename party'**
  String get renameParty;

  /// No description provided for @renamedTo.
  ///
  /// In en, this message translates to:
  /// **'Renamed to {name}'**
  String renamedTo(String name);

  /// No description provided for @renameFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not rename. Please try again.'**
  String get renameFailed;

  /// No description provided for @partyExistsTitle.
  ///
  /// In en, this message translates to:
  /// **'\"{name}\" already exists'**
  String partyExistsTitle(String name);

  /// No description provided for @partyExistsBody.
  ///
  /// In en, this message translates to:
  /// **'Merge \"{source}\" into \"{target}\" instead? All of its interactions will move there.'**
  String partyExistsBody(String source, String target);

  /// No description provided for @merge.
  ///
  /// In en, this message translates to:
  /// **'Merge'**
  String get merge;

  /// No description provided for @mergeInto.
  ///
  /// In en, this message translates to:
  /// **'Merge into another party'**
  String get mergeInto;

  /// No description provided for @noMergeTarget.
  ///
  /// In en, this message translates to:
  /// **'There is no other party to merge into.'**
  String get noMergeTarget;

  /// No description provided for @mergeFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not merge. Please try again.'**
  String get mergeFailed;

  /// No description provided for @mergeTitle.
  ///
  /// In en, this message translates to:
  /// **'Merge into \"{target}\"?'**
  String mergeTitle(String target);

  /// No description provided for @mergeBody.
  ///
  /// In en, this message translates to:
  /// **'{interactions} will move from \"{source}\" to \"{target}\", and \"{source}\" will be removed.'**
  String mergeBody(String interactions, String source, String target);

  /// No description provided for @mergedInto.
  ///
  /// In en, this message translates to:
  /// **'Merged into {name}'**
  String mergedInto(String name);

  /// No description provided for @mergePickTitle.
  ///
  /// In en, this message translates to:
  /// **'Merge \"{name}\" into…'**
  String mergePickTitle(String name);

  /// No description provided for @findParty.
  ///
  /// In en, this message translates to:
  /// **'Find a party'**
  String get findParty;

  /// No description provided for @partyActions.
  ///
  /// In en, this message translates to:
  /// **'Party actions'**
  String get partyActions;

  /// No description provided for @exportHistory.
  ///
  /// In en, this message translates to:
  /// **'Export history'**
  String get exportHistory;

  /// No description provided for @exportFormat.
  ///
  /// In en, this message translates to:
  /// **'Export {format}'**
  String exportFormat(String format);

  /// No description provided for @creatingPdf.
  ///
  /// In en, this message translates to:
  /// **'Creating PDF…'**
  String get creatingPdf;

  /// No description provided for @historyExported.
  ///
  /// In en, this message translates to:
  /// **'History exported'**
  String get historyExported;

  /// No description provided for @exportHistoryFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not export history. Please try again.'**
  String get exportHistoryFailed;

  /// No description provided for @loadHistoryFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load history. Please try again.'**
  String get loadHistoryFailed;

  /// No description provided for @loadingHistory.
  ///
  /// In en, this message translates to:
  /// **'Loading history'**
  String get loadingHistory;

  /// No description provided for @emptyHistory.
  ///
  /// In en, this message translates to:
  /// **'No interactions with this party'**
  String get emptyHistory;

  /// No description provided for @emptyHistoryBody.
  ///
  /// In en, this message translates to:
  /// **'Interactions recorded with this party, or moved to it, appear here.'**
  String get emptyHistoryBody;

  /// No description provided for @edit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get edit;

  /// No description provided for @undoNameClash.
  ///
  /// In en, this message translates to:
  /// **'Can\'t undo: a party named \"{name}\" exists now.'**
  String undoNameClash(String name);

  /// No description provided for @undoChanged.
  ///
  /// In en, this message translates to:
  /// **'Can\'t undo: some of these records have changed since.'**
  String get undoChanged;

  /// No description provided for @searchField.
  ///
  /// In en, this message translates to:
  /// **'Search conversations'**
  String get searchField;

  /// No description provided for @searching.
  ///
  /// In en, this message translates to:
  /// **'Searching'**
  String get searching;

  /// No description provided for @searchTitle.
  ///
  /// In en, this message translates to:
  /// **'Search your records'**
  String get searchTitle;

  /// No description provided for @searchBody.
  ///
  /// In en, this message translates to:
  /// **'Search by party, contact, summary or reference number.'**
  String get searchBody;

  /// No description provided for @searchCleared.
  ///
  /// In en, this message translates to:
  /// **'Search cleared. Type to search again.'**
  String get searchCleared;

  /// No description provided for @noMatches.
  ///
  /// In en, this message translates to:
  /// **'No matches'**
  String get noMatches;

  /// No description provided for @noMatchesBody.
  ///
  /// In en, this message translates to:
  /// **'Nothing matches \"{query}\". Check the spelling or try fewer words.'**
  String noMatchesBody(String query);

  /// No description provided for @searchFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not search. Please try again.'**
  String get searchFailed;

  /// No description provided for @searchMoreFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load more results.'**
  String get searchMoreFailed;

  /// No description provided for @loadingMoreResults.
  ///
  /// In en, this message translates to:
  /// **'Loading more results'**
  String get loadingMoreResults;

  /// No description provided for @reminderTitle.
  ///
  /// In en, this message translates to:
  /// **'Follow-up due'**
  String get reminderTitle;

  /// No description provided for @reminderBody.
  ///
  /// In en, this message translates to:
  /// **'Open My Little CRM to see details.'**
  String get reminderBody;

  /// No description provided for @reminderGone.
  ///
  /// In en, this message translates to:
  /// **'That follow-up no longer exists.'**
  String get reminderGone;

  /// No description provided for @remindersOff.
  ///
  /// In en, this message translates to:
  /// **'Reminders are off. Allow notifications to be reminded when follow-ups are due. If you have turned them off, turn them on again in Settings.'**
  String get remindersOff;

  /// No description provided for @notNow.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get notNow;

  /// No description provided for @allowNotifications.
  ///
  /// In en, this message translates to:
  /// **'Allow notifications'**
  String get allowNotifications;

  /// No description provided for @backupUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Backup and restore are not available in the demo.'**
  String get backupUnavailable;

  /// No description provided for @backupNotice.
  ///
  /// In en, this message translates to:
  /// **'The backup holds your whole ledger. It is NOT encrypted: anyone who can open the file can read your records. Keep it somewhere you trust.'**
  String get backupNotice;

  /// No description provided for @backupTitle.
  ///
  /// In en, this message translates to:
  /// **'Back up everything?'**
  String get backupTitle;

  /// No description provided for @backupAction.
  ///
  /// In en, this message translates to:
  /// **'Create unencrypted backup'**
  String get backupAction;

  /// No description provided for @creatingBackup.
  ///
  /// In en, this message translates to:
  /// **'Creating backup…'**
  String get creatingBackup;

  /// No description provided for @saveBackup.
  ///
  /// In en, this message translates to:
  /// **'Save backup'**
  String get saveBackup;

  /// No description provided for @backupSaved.
  ///
  /// In en, this message translates to:
  /// **'Backup saved (not encrypted)'**
  String get backupSaved;

  /// No description provided for @backupFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not create the backup. Please try again.'**
  String get backupFailed;

  /// No description provided for @chooseBackup.
  ///
  /// In en, this message translates to:
  /// **'Choose a My Little CRM backup'**
  String get chooseBackup;

  /// No description provided for @restoreFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not restore. Please try again.'**
  String get restoreFailed;

  /// No description provided for @restoreTitle.
  ///
  /// In en, this message translates to:
  /// **'Restore this backup?'**
  String get restoreTitle;

  /// No description provided for @restoreBody.
  ///
  /// In en, this message translates to:
  /// **'Backup from {when}: {parties} and {interactions}.\n\nIt replaces everything in this ledger. The current ledger is kept as a copy beside it first.'**
  String restoreBody(String when, String parties, String interactions);

  /// No description provided for @restoreAction.
  ///
  /// In en, this message translates to:
  /// **'Replace and restore'**
  String get restoreAction;

  /// No description provided for @restoring.
  ///
  /// In en, this message translates to:
  /// **'Checking and restoring…'**
  String get restoring;

  /// No description provided for @restored.
  ///
  /// In en, this message translates to:
  /// **'Restored {parties} and {interactions}'**
  String restored(String parties, String interactions);

  /// No description provided for @notRestored.
  ///
  /// In en, this message translates to:
  /// **'Not restored: {reason}'**
  String notRestored(String reason);

  /// No description provided for @restoreUnchanged.
  ///
  /// In en, this message translates to:
  /// **'Could not restore. Your ledger was not changed.'**
  String get restoreUnchanged;

  /// No description provided for @notABackup.
  ///
  /// In en, this message translates to:
  /// **'This file is not a My Little CRM backup.'**
  String get notABackup;

  /// No description provided for @backupDamaged.
  ///
  /// In en, this message translates to:
  /// **'This backup file is incomplete or damaged.'**
  String get backupDamaged;

  /// No description provided for @backupNewer.
  ///
  /// In en, this message translates to:
  /// **'This backup was made by a newer version of My Little CRM.'**
  String get backupNewer;

  /// No description provided for @exportNotice.
  ///
  /// In en, this message translates to:
  /// **'The file contains every party and interaction as plain, readable JSON. It is NOT encrypted: anyone who can open the file can read your records. Keep it somewhere you trust.'**
  String get exportNotice;

  /// No description provided for @exportTitle.
  ///
  /// In en, this message translates to:
  /// **'Export everything?'**
  String get exportTitle;

  /// No description provided for @exportAction.
  ///
  /// In en, this message translates to:
  /// **'Export unencrypted file'**
  String get exportAction;

  /// No description provided for @saveExport.
  ///
  /// In en, this message translates to:
  /// **'Save unencrypted export'**
  String get saveExport;

  /// No description provided for @exported.
  ///
  /// In en, this message translates to:
  /// **'Exported {parties} and {interactions} (not encrypted)'**
  String exported(String parties, String interactions);

  /// No description provided for @exportFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not export. Please try again.'**
  String get exportFailed;

  /// No description provided for @exportPdfTitle.
  ///
  /// In en, this message translates to:
  /// **'Export everything as PDF?'**
  String get exportPdfTitle;

  /// No description provided for @exportPdfAction.
  ///
  /// In en, this message translates to:
  /// **'Create PDF report'**
  String get exportPdfAction;

  /// No description provided for @creatingPdfReport.
  ///
  /// In en, this message translates to:
  /// **'Creating PDF report…'**
  String get creatingPdfReport;

  /// No description provided for @createPdfFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not create the PDF. Please try again.'**
  String get createPdfFailed;

  /// No description provided for @savePdfReport.
  ///
  /// In en, this message translates to:
  /// **'Save PDF report'**
  String get savePdfReport;

  /// No description provided for @savedPdfReport.
  ///
  /// In en, this message translates to:
  /// **'Saved PDF report (not encrypted, not importable)'**
  String get savedPdfReport;

  /// No description provided for @savePdfFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not save the PDF. Please try again.'**
  String get savePdfFailed;

  /// No description provided for @chooseExport.
  ///
  /// In en, this message translates to:
  /// **'Choose an \"Export everything\" file'**
  String get chooseExport;

  /// No description provided for @importFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not import. Please try again.'**
  String get importFailed;

  /// No description provided for @importTitle.
  ///
  /// In en, this message translates to:
  /// **'Import this export?'**
  String get importTitle;

  /// No description provided for @importBody.
  ///
  /// In en, this message translates to:
  /// **'Add {parties} and {interactions} to this empty ledger?'**
  String importBody(String parties, String interactions);

  /// No description provided for @importAction.
  ///
  /// In en, this message translates to:
  /// **'Import'**
  String get importAction;

  /// No description provided for @imported.
  ///
  /// In en, this message translates to:
  /// **'Imported {parties} and {interactions}'**
  String imported(String parties, String interactions);

  /// No description provided for @ledgerNotEmpty.
  ///
  /// In en, this message translates to:
  /// **'Import only works on an empty ledger. Delete existing records first.'**
  String get ledgerNotEmpty;

  /// No description provided for @invalidJson.
  ///
  /// In en, this message translates to:
  /// **'This file is not valid JSON.'**
  String get invalidJson;

  /// No description provided for @notAnExport.
  ///
  /// In en, this message translates to:
  /// **'This file is not a My Little CRM \"Export everything\" file.'**
  String get notAnExport;

  /// No description provided for @exportNewer.
  ///
  /// In en, this message translates to:
  /// **'This export was made by a newer version of My Little CRM.'**
  String get exportNewer;

  /// No description provided for @saveHistory.
  ///
  /// In en, this message translates to:
  /// **'Save communication history'**
  String get saveHistory;

  /// No description provided for @pdfUnsupportedText.
  ///
  /// In en, this message translates to:
  /// **'PDF export cannot safely display every character in this history. Choose JSON instead.'**
  String get pdfUnsupportedText;

  /// No description provided for @pdfAffected.
  ///
  /// In en, this message translates to:
  /// **'Affected: {names}.'**
  String pdfAffected(String names);

  /// No description provided for @pdfAndMore.
  ///
  /// In en, this message translates to:
  /// **'{names} and {count} more'**
  String pdfAndMore(String names, int count);

  /// No description provided for @pdfTooLong.
  ///
  /// In en, this message translates to:
  /// **'The history of \"{name}\" needs more than {pages} PDF pages, so no file was saved. Choose JSON instead.'**
  String pdfTooLong(String name, int pages);

  /// No description provided for @pdfNotice.
  ///
  /// In en, this message translates to:
  /// **'This PDF is a readable report. It is NOT encrypted: anyone who can open the file can read your records. It cannot be imported; only the JSON \"Export everything\" file can be imported.'**
  String get pdfNotice;

  /// No description provided for @pdfReportTitle.
  ///
  /// In en, this message translates to:
  /// **'My Little CRM - ledger report'**
  String get pdfReportTitle;

  /// No description provided for @pdfGenerated.
  ///
  /// In en, this message translates to:
  /// **'Generated {when}'**
  String pdfGenerated(String when);

  /// No description provided for @pdfContents.
  ///
  /// In en, this message translates to:
  /// **'Contents'**
  String get pdfContents;

  /// No description provided for @pdfNoInteractions.
  ///
  /// In en, this message translates to:
  /// **'No interactions recorded.'**
  String get pdfNoInteractions;

  /// No description provided for @pdfContact.
  ///
  /// In en, this message translates to:
  /// **'Contact'**
  String get pdfContact;

  /// No description provided for @pdfPhone.
  ///
  /// In en, this message translates to:
  /// **'Phone number'**
  String get pdfPhone;

  /// No description provided for @pdfEmail.
  ///
  /// In en, this message translates to:
  /// **'Email address'**
  String get pdfEmail;

  /// No description provided for @pdfReferences.
  ///
  /// In en, this message translates to:
  /// **'References'**
  String get pdfReferences;

  /// No description provided for @pdfCommitment.
  ///
  /// In en, this message translates to:
  /// **'Commitment'**
  String get pdfCommitment;

  /// No description provided for @pdfRecord.
  ///
  /// In en, this message translates to:
  /// **'Record'**
  String get pdfRecord;

  /// No description provided for @pdfCreated.
  ///
  /// In en, this message translates to:
  /// **'Created'**
  String get pdfCreated;

  /// No description provided for @reminderChannel.
  ///
  /// In en, this message translates to:
  /// **'Follow-up reminders'**
  String get reminderChannel;

  /// No description provided for @reminderChannelNote.
  ///
  /// In en, this message translates to:
  /// **'Reminders when a follow-up is due'**
  String get reminderChannelNote;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) => <String>[
    'de',
    'en',
    'es',
    'fr',
    'it',
    'ko',
    'pt',
  ].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'de':
      return AppLocalizationsDe();
    case 'en':
      return AppLocalizationsEn();
    case 'es':
      return AppLocalizationsEs();
    case 'fr':
      return AppLocalizationsFr();
    case 'it':
      return AppLocalizationsIt();
    case 'ko':
      return AppLocalizationsKo();
    case 'pt':
      return AppLocalizationsPt();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
