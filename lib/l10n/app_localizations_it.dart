// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Italian (`it`).
class AppLocalizationsIt extends AppLocalizations {
  AppLocalizationsIt([String locale = 'it']) : super(locale);

  @override
  String get cancel => 'Annulla';

  @override
  String get close => 'Chiudi';

  @override
  String get done => 'Fine';

  @override
  String get undo => 'Annulla';

  @override
  String get undone => 'Annullato';

  @override
  String get undoFailed => 'Impossibile annullare. Riprova.';

  @override
  String get retry => 'Riprova';

  @override
  String get tryAgain => 'Riprova';

  @override
  String get error => 'Errore';

  @override
  String get loading => 'Caricamento';

  @override
  String get openingRecords => 'Apertura dei tuoi dati';

  @override
  String get startupFailed =>
      'My Little CRM non è riuscita ad aprire i tuoi dati. Nulla è stato modificato o eliminato. Riprova.';

  @override
  String get demoBanner =>
      'Modalità demo: questa è una dimostrazione temporanea di My Little CRM. Le modifiche andranno perse quando aggiorni o chiudi questa pagina.';

  @override
  String get today => 'Oggi';

  @override
  String get yesterday => 'Ieri';

  @override
  String get tomorrow => 'Domani';

  @override
  String get methodPhone => 'Telefono';

  @override
  String get methodEmail => 'E-mail';

  @override
  String get methodSms => 'SMS';

  @override
  String get methodLetter => 'Lettera';

  @override
  String get methodChat => 'Chat';

  @override
  String get methodOther => 'Altro';

  @override
  String get statusOpen => 'Aperto';

  @override
  String get statusCompleted => 'Completato';

  @override
  String get navInteractions => 'Interazioni';

  @override
  String get navFollowUps => 'Promemoria';

  @override
  String get navParties => 'Contatti';

  @override
  String get navSearch => 'Cerca';

  @override
  String overdueCount(int count) {
    return '$count scaduti';
  }

  @override
  String followUpsOverdue(int count) {
    return 'Promemoria, $count scaduti';
  }

  @override
  String get addInteraction => 'Aggiungi interazione';

  @override
  String addInteractionShortcut(String keys) {
    return 'Aggiungi interazione ($keys)';
  }

  @override
  String get moreOptions => 'Altre opzioni';

  @override
  String get selectPartyHint =>
      'Seleziona un contatto per vederne la cronologia';

  @override
  String get selectInteractionHint =>
      'Seleziona un’interazione per vederla nella cronologia del contatto';

  @override
  String get keyboardShortcuts => 'Scorciatoie da tastiera';

  @override
  String shortcutRange(String first, String last) {
    return 'Da $first a $last';
  }

  @override
  String get shortcutSections => 'Interazioni, Promemoria, Contatti, Cerca';

  @override
  String get shortcutEscape =>
      'Chiudi l’editor, cancella la ricerca o la selezione';

  @override
  String get menuExportJson => 'Esporta tutto (JSON)';

  @override
  String get menuExportJsonNote => 'Non crittografato';

  @override
  String get menuExportJsonLong => 'Esporta tutto (JSON, non crittografato)';

  @override
  String get menuExportPdf => 'Esporta tutto (PDF)';

  @override
  String get menuExportPdfNote =>
      'Report leggibile · non crittografato né importabile';

  @override
  String get menuExportPdfLong => 'Esporta tutto (report PDF)';

  @override
  String get menuImport => 'Importa un’esportazione';

  @override
  String get menuImportNote => 'Solo in un registro vuoto';

  @override
  String get menuImportLong => 'Importa un’esportazione (solo registro vuoto)';

  @override
  String get menuBackup => 'Esegui backup…';

  @override
  String get menuBackupNote => 'Intero registro · non crittografato';

  @override
  String get menuBackupLong =>
      'Esegui backup… (intero registro, non crittografato)';

  @override
  String get menuRestore => 'Ripristina da backup…';

  @override
  String get menuRestoreNote => 'Sostituisce questo registro';

  @override
  String get menuRestoreLong =>
      'Ripristina da backup… (sostituisce questo registro)';

  @override
  String get settings => 'Impostazioni';

  @override
  String get settingsLanguage => 'Lingua';

  @override
  String get settingsLanguageSystem => 'Come il dispositivo';

  @override
  String get settingsAppearance => 'Aspetto';

  @override
  String get settingsAppearanceSystem => 'Sistema';

  @override
  String get settingsAppearanceLight => 'Chiaro';

  @override
  String get settingsAppearanceDark => 'Scuro';

  @override
  String get settingsReminderDetails => 'Mostra i dettagli nelle notifiche';

  @override
  String get settingsReminderDetailsNote => 'Nome del contatto e riepilogo';

  @override
  String get settingsReminderHelp =>
      'Le notifiche possono apparire sulla schermata di blocco. Se disattivato, mostrano solo \"Promemoria in scadenza\". Quelle già mostrate mantengono il loro testo.';

  @override
  String get settingsSaveFailed =>
      'Impossibile salvare questa impostazione. Resta valida finché non chiudi l’app.';

  @override
  String settingsVersion(String version) {
    return 'Versione $version';
  }

  @override
  String get settingsAbout => 'Informazioni';

  @override
  String get settingsLegal => 'Note legali';

  @override
  String get openSourceLicences => 'Licenze open source';

  @override
  String get searchLicences => 'Cerca licenze';

  @override
  String get clearSearch => 'Cancella ricerca';

  @override
  String get loadingLicences => 'Caricamento delle licenze';

  @override
  String get loadLicencesFailed => 'Impossibile caricare le licenze. Riprova.';

  @override
  String licenceCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count note',
      one: '1 nota',
    );
    return '$_temp0';
  }

  @override
  String get contactSupport => 'Contatta l’assistenza';

  @override
  String contactSupportFailed(String email) {
    return 'Impossibile aprire un’app di posta. Scrivi a $email.';
  }

  @override
  String get newInteraction => 'Nuova interazione';

  @override
  String get editInteraction => 'Modifica interazione';

  @override
  String get partyField => 'Azienda o persona';

  @override
  String get partyFieldHelp =>
      'Modifica per spostare l’interazione a un altro contatto';

  @override
  String get partyRequired => 'Inserisci un’azienda o una persona';

  @override
  String get summaryField => 'Di cosa si è parlato?';

  @override
  String get summaryRequired => 'Inserisci un riepilogo della conversazione';

  @override
  String get methodField => 'Mezzo';

  @override
  String get contactField => 'Referente (facoltativo)';

  @override
  String get phoneField => 'Numero di telefono (facoltativo)';

  @override
  String get emailField => 'Indirizzo email (facoltativo)';

  @override
  String get referencesField => 'Numeri di riferimento (separati da virgole)';

  @override
  String get commitmentField => 'Accordo o promessa (facoltativo)';

  @override
  String occurredAt(String when) {
    return 'Data: $when';
  }

  @override
  String get futureDateHint =>
      'Questa data è nel futuro. Puoi comunque salvarla.';

  @override
  String get addFollowUpDate => 'Aggiungi data promemoria';

  @override
  String followUpAt(String when) {
    return 'Promemoria: $when';
  }

  @override
  String get changeDueTime => 'Cambia orario';

  @override
  String get addDueTime => 'Aggiungi orario (facoltativo)';

  @override
  String get removeTime => 'Rimuovi orario';

  @override
  String get removeFollowUp => 'Rimuovi promemoria';

  @override
  String get followUpBeforeHint =>
      'Il promemoria è precedente alla data dell’interazione.';

  @override
  String get noTimeHint => 'Senza orario, scade alla fine della giornata.';

  @override
  String get completedHint =>
      'Questo promemoria è completato. Scegli una data per riaprirlo.';

  @override
  String get saveInteraction => 'Salva interazione';

  @override
  String get deleteInteraction => 'Elimina interazione';

  @override
  String get save => 'Salva';

  @override
  String get followUp => 'Promemoria';

  @override
  String get discardTitle => 'Scartare le modifiche?';

  @override
  String get discardBody =>
      'Le modifiche a questa interazione non sono salvate.';

  @override
  String get keepEditing => 'Continua a modificare';

  @override
  String get discard => 'Scarta';

  @override
  String get saveFailed => 'Impossibile salvare. Riprova.';

  @override
  String get interactionGone =>
      'Questa interazione è stata eliminata, quindi la modifica non è stata salvata.';

  @override
  String get deleteInteractionTitle => 'Eliminare questa interazione?';

  @override
  String get deleteInteractionBody =>
      'Sarà rimossa dalla cronologia del contatto e dalla ricerca.';

  @override
  String get delete => 'Elimina';

  @override
  String get interactionDeleted => 'Interazione eliminata';

  @override
  String get restoreInteractionFailed =>
      'Impossibile ripristinare l’interazione.';

  @override
  String get deleteFailed => 'Impossibile eliminare. Riprova.';

  @override
  String get attachments => 'Allegati';

  @override
  String get attachFile => 'Allega file';

  @override
  String attachmentTooLarge(String name) {
    return '$name supera i 25 MB e non è stato allegato.';
  }

  @override
  String get attachFailed => 'Impossibile allegare il file. Riprova.';

  @override
  String attachmentOpen(String name) {
    return 'Apri $name';
  }

  @override
  String attachmentOpenFailed(String name) {
    return 'Impossibile aprire $name. Prova a salvarne una copia.';
  }

  @override
  String attachmentSaveCopy(String name) {
    return 'Salva una copia di $name';
  }

  @override
  String attachmentSaved(String name) {
    return 'Copia di $name salvata';
  }

  @override
  String get attachmentSaveFailed => 'Impossibile salvare il file. Riprova.';

  @override
  String attachmentRemove(String name) {
    return 'Rimuovi $name';
  }

  @override
  String attachmentCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count allegati',
      one: '1 allegato',
    );
    return '$_temp0';
  }

  @override
  String get attachmentMissing => 'Un file allegato non è più disponibile.';

  @override
  String get exportNoAttachments =>
      'I file allegati non sono inclusi. Usa \"Esegui backup…\" per conservarli.';

  @override
  String interactionCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count interazioni',
      one: '1 interazione',
    );
    return '$_temp0';
  }

  @override
  String partyCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count contatti',
      one: '1 contatto',
    );
    return '$_temp0';
  }

  @override
  String get loadingInteractions => 'Caricamento delle interazioni';

  @override
  String get loadInteractionsFailed =>
      'Impossibile caricare le interazioni. Riprova.';

  @override
  String get noInteractionsYet => 'Ancora nessuna interazione';

  @override
  String get noInteractionsYetBody =>
      'Registra una chiamata, un’e-mail o una visita, con eventuali promesse o promemoria.';

  @override
  String get loadMoreFailed => 'Impossibile caricare altro';

  @override
  String get loadingMoreInteractions => 'Caricamento di altre interazioni';

  @override
  String followUpCompletedDue(String when) {
    return 'Promemoria completato (scadenza: $when)';
  }

  @override
  String followUpOverdueDue(String when) {
    return 'Promemoria scaduto (scadenza: $when)';
  }

  @override
  String followUpDue(String when) {
    return 'Promemoria per: $when';
  }

  @override
  String get overdue => 'Scaduti';

  @override
  String get dueToday => 'In scadenza oggi';

  @override
  String get upcoming => 'In arrivo';

  @override
  String sectionCount(String section, int count) {
    return '$section ($count)';
  }

  @override
  String overdueWasDue(String when) {
    return 'Scaduto · scadenza: $when';
  }

  @override
  String dueAt(String when) {
    return 'Scadenza: $when';
  }

  @override
  String completedWasDue(String when) {
    return 'Completato · scadenza: $when';
  }

  @override
  String get completeFollowUp => 'Completa promemoria';

  @override
  String get reopenFollowUp => 'Riapri promemoria';

  @override
  String get completeFailed => 'Impossibile completare il promemoria. Riprova.';

  @override
  String get reopenFailed => 'Impossibile riaprire il promemoria. Riprova.';

  @override
  String completedSummary(String summary) {
    return 'Completato: $summary';
  }

  @override
  String get followUpConflict =>
      'Questo promemoria è stato modificato o eliminato nel frattempo. Nulla è cambiato.';

  @override
  String get loadFollowUpsFailed =>
      'Impossibile caricare i promemoria. Riprova.';

  @override
  String get loadingFollowUps => 'Caricamento dei promemoria';

  @override
  String get noFollowUps => 'Nessun promemoria in sospeso';

  @override
  String get noFollowUpsBody =>
      'Sei in pari. I promemoria aggiunti a un’interazione appaiono qui, raggruppati per scadenza.';

  @override
  String get unknownParty => 'Contatto sconosciuto';

  @override
  String recentlyCompleted(int count) {
    return 'Completati di recente ($count)';
  }

  @override
  String get filterParties => 'Filtra contatti';

  @override
  String get clearFilter => 'Cancella filtro';

  @override
  String get loadPartiesFailed => 'Impossibile caricare i contatti. Riprova.';

  @override
  String get loadingParties => 'Caricamento dei contatti';

  @override
  String get noPartiesYet => 'Ancora nessun contatto';

  @override
  String get noPartiesYetBody =>
      'Un contatto è un’azienda o una persona con cui hai a che fare. Appare qui quando registri un’interazione.';

  @override
  String noPartiesMatch(String filter) {
    return 'Nessun contatto corrisponde a \"$filter\".';
  }

  @override
  String lastContact(String when) {
    return 'Ultimo contatto: $when';
  }

  @override
  String get noInteractions => 'Nessuna interazione';

  @override
  String deleteNamed(String name) {
    return 'Elimina $name';
  }

  @override
  String deletePartyTitle(String name) {
    return 'Eliminare \"$name\"?';
  }

  @override
  String get deleteEmptyPartyBody =>
      'Questo contatto non ha interazioni. L’azione non può essere annullata.';

  @override
  String get deleteParty => 'Elimina contatto';

  @override
  String partyKept(String name) {
    return '$name ora ha delle interazioni, quindi è stato mantenuto.';
  }

  @override
  String deletedNamed(String name) {
    return '$name eliminato';
  }

  @override
  String get deletePartyEmptyUndo =>
      'Questo contatto non ha interazioni. Puoi annullare per qualche secondo.';

  @override
  String deletePartyUndo(String interactions) {
    return 'Verranno eliminate anche $interactions. Puoi annullare per qualche secondo.';
  }

  @override
  String deletePartyAnd(String count) {
    return 'Elimina contatto e $count';
  }

  @override
  String get rename => 'Rinomina';

  @override
  String get renameParty => 'Rinomina contatto';

  @override
  String renamedTo(String name) {
    return 'Rinominato in $name';
  }

  @override
  String get renameFailed => 'Impossibile rinominare. Riprova.';

  @override
  String partyExistsTitle(String name) {
    return '\"$name\" esiste già';
  }

  @override
  String partyExistsBody(String source, String target) {
    return 'Unire \"$source\" a \"$target\"? Tutte le interazioni verranno spostate lì.';
  }

  @override
  String get merge => 'Unisci';

  @override
  String get mergeInto => 'Unisci a un altro contatto';

  @override
  String get noMergeTarget => 'Non c’è un altro contatto a cui unire.';

  @override
  String get mergeFailed => 'Impossibile unire. Riprova.';

  @override
  String mergeTitle(String target) {
    return 'Unire a \"$target\"?';
  }

  @override
  String mergeBody(String interactions, String source, String target) {
    return '$interactions: spostamento da \"$source\" a \"$target\"; \"$source\" verrà rimosso.';
  }

  @override
  String mergedInto(String name) {
    return 'Unito a $name';
  }

  @override
  String mergePickTitle(String name) {
    return 'Unisci \"$name\" a…';
  }

  @override
  String get findParty => 'Trova un contatto';

  @override
  String get partyActions => 'Azioni sul contatto';

  @override
  String get exportHistory => 'Esporta cronologia';

  @override
  String exportFormat(String format) {
    return 'Esporta $format';
  }

  @override
  String get creatingPdf => 'Creazione del PDF…';

  @override
  String get historyExported => 'Cronologia esportata';

  @override
  String get exportHistoryFailed =>
      'Impossibile esportare la cronologia. Riprova.';

  @override
  String get loadHistoryFailed =>
      'Impossibile caricare la cronologia. Riprova.';

  @override
  String get loadingHistory => 'Caricamento della cronologia';

  @override
  String get emptyHistory => 'Nessuna interazione con questo contatto';

  @override
  String get emptyHistoryBody =>
      'Qui appaiono le interazioni registrate con questo contatto o spostate a esso.';

  @override
  String get edit => 'Modifica';

  @override
  String undoNameClash(String name) {
    return 'Impossibile annullare: ora esiste un contatto chiamato \"$name\".';
  }

  @override
  String get undoChanged =>
      'Impossibile annullare: alcuni di questi dati sono cambiati nel frattempo.';

  @override
  String get searchField => 'Cerca nelle conversazioni';

  @override
  String get searching => 'Ricerca in corso';

  @override
  String get searchTitle => 'Cerca nei tuoi dati';

  @override
  String get searchBody =>
      'Cerca per contatto, referente, riepilogo o numero di riferimento.';

  @override
  String get searchCleared =>
      'Ricerca cancellata. Digita per cercare di nuovo.';

  @override
  String get noMatches => 'Nessun risultato';

  @override
  String noMatchesBody(String query) {
    return 'Nessun risultato per \"$query\". Controlla l’ortografia o prova con meno parole.';
  }

  @override
  String get searchFailed => 'Impossibile cercare. Riprova.';

  @override
  String get searchMoreFailed => 'Impossibile caricare altri risultati.';

  @override
  String get loadingMoreResults => 'Caricamento di altri risultati';

  @override
  String get reminderTitle => 'Promemoria in scadenza';

  @override
  String get reminderBody => 'Apri My Little CRM per vedere i dettagli.';

  @override
  String get reminderGone => 'Questo promemoria non esiste più.';

  @override
  String get remindersOff =>
      'Le notifiche sono disattivate. Consentile per ricevere un avviso quando scade un promemoria. Se le hai disattivate, riattivale in Impostazioni.';

  @override
  String get notNow => 'Non ora';

  @override
  String get allowNotifications => 'Consenti notifiche';

  @override
  String get backupUnavailable =>
      'Backup e ripristino non sono disponibili nella demo.';

  @override
  String get backupNotice =>
      'Il backup contiene l’intero registro. NON è crittografato: chiunque possa aprire il file può leggere i tuoi dati. Conservalo in un luogo sicuro.';

  @override
  String get backupTitle => 'Eseguire il backup di tutto?';

  @override
  String get backupAction => 'Crea backup non crittografato';

  @override
  String get creatingBackup => 'Creazione del backup…';

  @override
  String get saveBackup => 'Salva backup';

  @override
  String get backupSaved => 'Backup salvato (non crittografato)';

  @override
  String get backupFailed => 'Impossibile creare il backup. Riprova.';

  @override
  String get chooseBackup => 'Scegli un backup di My Little CRM';

  @override
  String get restoreFailed => 'Impossibile ripristinare. Riprova.';

  @override
  String get restoreTitle => 'Ripristinare questo backup?';

  @override
  String restoreBody(String when, String parties, String interactions) {
    return 'Backup del $when: $parties e $interactions.\n\nSostituisce tutto il contenuto di questo registro. Prima viene conservata una copia del registro attuale.';
  }

  @override
  String get restoreAction => 'Sostituisci e ripristina';

  @override
  String get restoring => 'Verifica e ripristino…';

  @override
  String restored(String parties, String interactions) {
    return 'Ripristino: $parties e $interactions';
  }

  @override
  String notRestored(String reason) {
    return 'Non ripristinato: $reason';
  }

  @override
  String get restoreUnchanged =>
      'Impossibile ripristinare. Il registro non è stato modificato.';

  @override
  String get notABackup => 'Questo file non è un backup di My Little CRM.';

  @override
  String get backupDamaged =>
      'Questo file di backup è incompleto o danneggiato.';

  @override
  String get backupNewer =>
      'Questo backup è stato creato con una versione più recente di My Little CRM.';

  @override
  String get exportNotice =>
      'Il file contiene tutti i contatti e le interazioni in JSON leggibile. NON è crittografato: chiunque possa aprirlo può leggere i tuoi dati. Conservalo in un luogo sicuro.';

  @override
  String get exportTitle => 'Esportare tutto?';

  @override
  String get exportAction => 'Esporta file non crittografato';

  @override
  String get saveExport => 'Salva esportazione non crittografata';

  @override
  String exported(String parties, String interactions) {
    return 'Esportazione: $parties e $interactions (non crittografata)';
  }

  @override
  String get exportFailed => 'Impossibile esportare. Riprova.';

  @override
  String get exportPdfTitle => 'Esportare tutto in PDF?';

  @override
  String get exportPdfAction => 'Crea report PDF';

  @override
  String get creatingPdfReport => 'Creazione del report PDF…';

  @override
  String get createPdfFailed => 'Impossibile creare il PDF. Riprova.';

  @override
  String get savePdfReport => 'Salva report PDF';

  @override
  String get savedPdfReport =>
      'Report PDF salvato (non crittografato, non importabile)';

  @override
  String get savePdfFailed => 'Impossibile salvare il PDF. Riprova.';

  @override
  String get chooseExport => 'Scegli un file \"Esporta tutto\"';

  @override
  String get importFailed => 'Impossibile importare. Riprova.';

  @override
  String get importTitle => 'Importare questa esportazione?';

  @override
  String importBody(String parties, String interactions) {
    return 'Aggiungere $parties e $interactions a questo registro vuoto?';
  }

  @override
  String get importAction => 'Importa';

  @override
  String imported(String parties, String interactions) {
    return 'Importazione: $parties e $interactions';
  }

  @override
  String get ledgerNotEmpty =>
      'L’importazione funziona solo in un registro vuoto. Elimina prima i dati esistenti.';

  @override
  String get invalidJson => 'Questo file non è un JSON valido.';

  @override
  String get notAnExport =>
      'Questo file non è un file \"Esporta tutto\" di My Little CRM.';

  @override
  String get exportNewer =>
      'Questa esportazione è stata creata con una versione più recente di My Little CRM.';

  @override
  String get saveHistory => 'Salva cronologia delle comunicazioni';

  @override
  String get pdfUnsupportedText =>
      'Il PDF non può mostrare correttamente tutti i caratteri di questa cronologia. Scegli JSON.';

  @override
  String pdfAffected(String names) {
    return 'Contatti interessati: $names.';
  }

  @override
  String pdfAndMore(String names, int count) {
    return '$names e altri $count';
  }

  @override
  String pdfTooLong(String name, int pages) {
    return 'La cronologia di \"$name\" richiede più di $pages pagine PDF, quindi nessun file è stato salvato. Scegli JSON.';
  }

  @override
  String get pdfNotice =>
      'Questo PDF è un report leggibile. NON è crittografato: chiunque possa aprire il file può leggere i tuoi dati. Non può essere importato; si può importare solo il file JSON \"Esporta tutto\".';

  @override
  String get pdfReportTitle => 'My Little CRM - report del registro';

  @override
  String pdfGenerated(String when) {
    return 'Generato: $when';
  }

  @override
  String get pdfContents => 'Indice';

  @override
  String get pdfNoInteractions => 'Nessuna interazione registrata.';

  @override
  String get pdfContact => 'Referente';

  @override
  String get pdfPhone => 'Numero di telefono';

  @override
  String get pdfEmail => 'Indirizzo email';

  @override
  String get pdfReferences => 'Riferimenti';

  @override
  String get pdfCommitment => 'Impegno';

  @override
  String get pdfRecord => 'Record';

  @override
  String get pdfCreated => 'Creato';

  @override
  String get reminderChannel => 'Promemoria dei follow-up';

  @override
  String get reminderChannelNote => 'Promemoria quando scade un follow-up';
}
