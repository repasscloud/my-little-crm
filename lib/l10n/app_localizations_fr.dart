// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for French (`fr`).
class AppLocalizationsFr extends AppLocalizations {
  AppLocalizationsFr([String locale = 'fr']) : super(locale);

  @override
  String get cancel => 'Annuler';

  @override
  String get close => 'Fermer';

  @override
  String get done => 'Terminé';

  @override
  String get undo => 'Annuler';

  @override
  String get undone => 'Action annulée';

  @override
  String get undoFailed => 'Impossible d’annuler. Veuillez réessayer.';

  @override
  String get retry => 'Réessayer';

  @override
  String get tryAgain => 'Réessayer';

  @override
  String get error => 'Erreur';

  @override
  String get loading => 'Chargement';

  @override
  String get openingRecords => 'Ouverture de vos données';

  @override
  String get startupFailed =>
      'My Little CRM n’a pas pu ouvrir vos données. Rien n’a été modifié ni supprimé. Veuillez réessayer.';

  @override
  String get demoBanner =>
      'Mode démo : ceci est une démonstration temporaire de My Little CRM. Vos modifications seront perdues si vous actualisez ou fermez cette page.';

  @override
  String get today => 'Aujourd’hui';

  @override
  String get yesterday => 'Hier';

  @override
  String get tomorrow => 'Demain';

  @override
  String get methodPhone => 'Téléphone';

  @override
  String get methodEmail => 'E-mail';

  @override
  String get methodSms => 'SMS';

  @override
  String get methodLetter => 'Courrier';

  @override
  String get methodChat => 'Chat';

  @override
  String get methodOther => 'Autre';

  @override
  String get statusOpen => 'En cours';

  @override
  String get statusCompleted => 'Terminé';

  @override
  String get navInteractions => 'Échanges';

  @override
  String get navFollowUps => 'Suivis';

  @override
  String get navParties => 'Contacts';

  @override
  String get navSearch => 'Rechercher';

  @override
  String overdueCount(int count) {
    return '$count en retard';
  }

  @override
  String followUpsOverdue(int count) {
    return 'Suivis, $count en retard';
  }

  @override
  String get addInteraction => 'Ajouter un échange';

  @override
  String addInteractionShortcut(String keys) {
    return 'Ajouter un échange ($keys)';
  }

  @override
  String get moreOptions => 'Plus d’options';

  @override
  String get selectPartyHint =>
      'Sélectionnez un contact pour voir son historique';

  @override
  String get selectInteractionHint =>
      'Sélectionnez un échange pour le voir dans l’historique du contact';

  @override
  String get keyboardShortcuts => 'Raccourcis clavier';

  @override
  String shortcutRange(String first, String last) {
    return '$first à $last';
  }

  @override
  String get shortcutSections => 'Échanges, Suivis, Contacts, Rechercher';

  @override
  String get shortcutEscape =>
      'Fermer l’éditeur, effacer la recherche ou la sélection';

  @override
  String get menuExportJson => 'Tout exporter (JSON)';

  @override
  String get menuExportJsonNote => 'Non chiffré';

  @override
  String get menuExportJsonLong => 'Tout exporter (JSON, non chiffré)';

  @override
  String get menuExportPdf => 'Tout exporter (PDF)';

  @override
  String get menuExportPdfNote =>
      'Rapport lisible · non chiffré, non importable';

  @override
  String get menuExportPdfLong => 'Tout exporter (rapport PDF)';

  @override
  String get menuImport => 'Importer un export';

  @override
  String get menuImportNote => 'Uniquement dans un registre vide';

  @override
  String get menuImportLong => 'Importer un export (registre vide uniquement)';

  @override
  String get menuBackup => 'Sauvegarder…';

  @override
  String get menuBackupNote => 'Registre complet · non chiffré';

  @override
  String get menuBackupLong => 'Sauvegarder… (registre complet, non chiffré)';

  @override
  String get menuRestore => 'Restaurer une sauvegarde…';

  @override
  String get menuRestoreNote => 'Remplace ce registre';

  @override
  String get menuRestoreLong =>
      'Restaurer une sauvegarde… (remplace ce registre)';

  @override
  String get settings => 'Réglages';

  @override
  String get settingsLanguage => 'Langue';

  @override
  String get settingsLanguageSystem => 'Comme l’appareil';

  @override
  String get settingsAppearance => 'Apparence';

  @override
  String get settingsAppearanceSystem => 'Système';

  @override
  String get settingsAppearanceLight => 'Clair';

  @override
  String get settingsAppearanceDark => 'Sombre';

  @override
  String get settingsReminderDetails => 'Afficher les détails dans les rappels';

  @override
  String get settingsReminderDetailsNote => 'Nom du contact et résumé';

  @override
  String get settingsReminderHelp =>
      'Les rappels peuvent apparaître sur l’écran verrouillé. Si cette option est désactivée, ils indiquent seulement « Suivi à faire ». Les rappels déjà affichés gardent leur texte.';

  @override
  String get settingsSaveFailed =>
      'Impossible d’enregistrer ce réglage. Il s’applique jusqu’à la fermeture de l’app.';

  @override
  String settingsVersion(String version) {
    return 'Version $version';
  }

  @override
  String get settingsAbout => 'À propos';

  @override
  String get settingsLegal => 'Mentions légales';

  @override
  String get openSourceLicences => 'Licences open source';

  @override
  String get searchLicences => 'Rechercher une licence';

  @override
  String get clearSearch => 'Effacer la recherche';

  @override
  String get loadingLicences => 'Chargement des licences';

  @override
  String get loadLicencesFailed =>
      'Impossible de charger les licences. Veuillez réessayer.';

  @override
  String licenceCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count mentions',
      one: '1 mention',
    );
    return '$_temp0';
  }

  @override
  String get contactSupport => 'Contacter l’assistance';

  @override
  String contactSupportFailed(String email) {
    return 'Impossible d’ouvrir une app de messagerie. Écrivez à $email.';
  }

  @override
  String get newInteraction => 'Nouvel échange';

  @override
  String get editInteraction => 'Modifier l’échange';

  @override
  String get partyField => 'Entreprise ou personne';

  @override
  String get partyFieldHelp =>
      'Modifiez ce champ pour déplacer l’échange vers un autre contact';

  @override
  String get partyRequired => 'Indiquez une entreprise ou une personne';

  @override
  String get summaryField => 'De quoi avez-vous parlé ?';

  @override
  String get summaryRequired => 'Résumez la discussion';

  @override
  String get methodField => 'Moyen';

  @override
  String get contactField => 'Interlocuteur (facultatif)';

  @override
  String get phoneField => 'Numéro de téléphone (facultatif)';

  @override
  String get emailField => 'Adresse e-mail (facultatif)';

  @override
  String get referencesField =>
      'Numéros de référence (séparés par des virgules)';

  @override
  String get commitmentField => 'Accord ou promesse (facultatif)';

  @override
  String occurredAt(String when) {
    return 'Date : $when';
  }

  @override
  String get futureDateHint =>
      'Cette date est dans le futur. Vous pouvez quand même l’enregistrer.';

  @override
  String get addFollowUpDate => 'Ajouter une date de suivi';

  @override
  String followUpAt(String when) {
    return 'Suivi : $when';
  }

  @override
  String get changeDueTime => 'Modifier l’heure';

  @override
  String get addDueTime => 'Ajouter une heure (facultatif)';

  @override
  String get removeTime => 'Supprimer l’heure';

  @override
  String get removeFollowUp => 'Supprimer le suivi';

  @override
  String get followUpBeforeHint =>
      'Le suivi est antérieur à la date de l’échange.';

  @override
  String get noTimeHint => 'Sans heure, l’échéance est à la fin de la journée.';

  @override
  String get completedHint =>
      'Ce suivi est terminé. Choisissez une date pour le rouvrir.';

  @override
  String get saveInteraction => 'Enregistrer l’échange';

  @override
  String get deleteInteraction => 'Supprimer l’échange';

  @override
  String get save => 'Enregistrer';

  @override
  String get followUp => 'Suivi';

  @override
  String get discardTitle => 'Abandonner les modifications ?';

  @override
  String get discardBody =>
      'Vos modifications de cet échange ne sont pas enregistrées.';

  @override
  String get keepEditing => 'Continuer';

  @override
  String get discard => 'Abandonner';

  @override
  String get saveFailed => 'Impossible d’enregistrer. Veuillez réessayer.';

  @override
  String get interactionGone =>
      'Cet échange a été supprimé ; la modification n’a pas été enregistrée.';

  @override
  String get deleteInteractionTitle => 'Supprimer cet échange ?';

  @override
  String get deleteInteractionBody =>
      'Il sera retiré de l’historique du contact et de la recherche.';

  @override
  String get delete => 'Supprimer';

  @override
  String get interactionDeleted => 'Échange supprimé';

  @override
  String get restoreInteractionFailed => 'Impossible de restaurer l’échange.';

  @override
  String get deleteFailed => 'Impossible de supprimer. Veuillez réessayer.';

  @override
  String get attachments => 'Pièces jointes';

  @override
  String get attachFile => 'Joindre des fichiers';

  @override
  String attachmentTooLarge(String name) {
    return '$name dépasse 25 Mo et n’a pas été joint.';
  }

  @override
  String get attachFailed =>
      'Impossible de joindre le fichier. Veuillez réessayer.';

  @override
  String attachmentOpen(String name) {
    return 'Ouvrir $name';
  }

  @override
  String attachmentOpenFailed(String name) {
    return 'Impossible d’ouvrir $name. Essayez d’enregistrer une copie.';
  }

  @override
  String attachmentSaveCopy(String name) {
    return 'Enregistrer une copie de $name';
  }

  @override
  String attachmentSaved(String name) {
    return 'Copie de $name enregistrée';
  }

  @override
  String get attachmentSaveFailed =>
      'Impossible d’enregistrer le fichier. Veuillez réessayer.';

  @override
  String attachmentRemove(String name) {
    return 'Retirer $name';
  }

  @override
  String attachmentCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pièces jointes',
      one: '1 pièce jointe',
    );
    return '$_temp0';
  }

  @override
  String get attachmentMissing => 'Une pièce jointe n’est plus disponible.';

  @override
  String get exportNoAttachments =>
      'Les pièces jointes ne sont pas incluses. Utilisez « Sauvegarder… » pour les conserver.';

  @override
  String interactionCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count échanges',
      one: '1 échange',
      zero: '0 échange',
    );
    return '$_temp0';
  }

  @override
  String partyCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count contacts',
      one: '1 contact',
      zero: '0 contact',
    );
    return '$_temp0';
  }

  @override
  String get loadingInteractions => 'Chargement des échanges';

  @override
  String get loadInteractionsFailed =>
      'Impossible de charger les échanges. Veuillez réessayer.';

  @override
  String get noInteractionsYet => 'Aucun échange pour l’instant';

  @override
  String get noInteractionsYetBody =>
      'Notez un appel, un e-mail ou une visite, avec les promesses ou suivis qui en découlent.';

  @override
  String get loadMoreFailed => 'Impossible d’en charger plus';

  @override
  String get loadingMoreInteractions => 'Chargement d’autres échanges';

  @override
  String followUpCompletedDue(String when) {
    return 'Suivi terminé (échéance : $when)';
  }

  @override
  String followUpOverdueDue(String when) {
    return 'Suivi en retard (échéance : $when)';
  }

  @override
  String followUpDue(String when) {
    return 'Suivi prévu : $when';
  }

  @override
  String get overdue => 'En retard';

  @override
  String get dueToday => 'Pour aujourd’hui';

  @override
  String get upcoming => 'À venir';

  @override
  String sectionCount(String section, int count) {
    return '$section ($count)';
  }

  @override
  String overdueWasDue(String when) {
    return 'En retard · échéance : $when';
  }

  @override
  String dueAt(String when) {
    return 'Échéance : $when';
  }

  @override
  String completedWasDue(String when) {
    return 'Terminé · échéance : $when';
  }

  @override
  String get completeFollowUp => 'Terminer le suivi';

  @override
  String get reopenFollowUp => 'Rouvrir le suivi';

  @override
  String get completeFailed =>
      'Impossible de terminer le suivi. Veuillez réessayer.';

  @override
  String get reopenFailed =>
      'Impossible de rouvrir le suivi. Veuillez réessayer.';

  @override
  String completedSummary(String summary) {
    return 'Terminé : $summary';
  }

  @override
  String get followUpConflict =>
      'Ce suivi a été modifié ou supprimé entre-temps. Rien n’a été changé.';

  @override
  String get loadFollowUpsFailed =>
      'Impossible de charger les suivis. Veuillez réessayer.';

  @override
  String get loadingFollowUps => 'Chargement des suivis';

  @override
  String get noFollowUps => 'Aucun suivi en attente';

  @override
  String get noFollowUpsBody =>
      'Vous êtes à jour. Les suivis ajoutés à un échange apparaissent ici, regroupés par échéance.';

  @override
  String get unknownParty => 'Contact inconnu';

  @override
  String recentlyCompleted(int count) {
    return 'Terminés récemment ($count)';
  }

  @override
  String get filterParties => 'Filtrer les contacts';

  @override
  String get clearFilter => 'Effacer le filtre';

  @override
  String get loadPartiesFailed =>
      'Impossible de charger les contacts. Veuillez réessayer.';

  @override
  String get loadingParties => 'Chargement des contacts';

  @override
  String get noPartiesYet => 'Aucun contact pour l’instant';

  @override
  String get noPartiesYetBody =>
      'Un contact est une entreprise ou une personne avec qui vous traitez. Il apparaît ici dès que vous notez un échange.';

  @override
  String noPartiesMatch(String filter) {
    return 'Aucun contact ne correspond à « $filter ».';
  }

  @override
  String lastContact(String when) {
    return 'Dernier contact : $when';
  }

  @override
  String get noInteractions => 'Aucun échange';

  @override
  String deleteNamed(String name) {
    return 'Supprimer $name';
  }

  @override
  String deletePartyTitle(String name) {
    return 'Supprimer « $name » ?';
  }

  @override
  String get deleteEmptyPartyBody =>
      'Ce contact n’a aucun échange. Cette action est irréversible.';

  @override
  String get deleteParty => 'Supprimer le contact';

  @override
  String partyKept(String name) {
    return '$name a maintenant des échanges et a été conservé.';
  }

  @override
  String deletedNamed(String name) {
    return '$name supprimé';
  }

  @override
  String get deletePartyEmptyUndo =>
      'Ce contact n’a aucun échange. Vous pourrez annuler pendant quelques secondes.';

  @override
  String deletePartyUndo(String interactions) {
    return 'Cela supprime aussi $interactions. Vous pourrez annuler pendant quelques secondes.';
  }

  @override
  String deletePartyAnd(String count) {
    return 'Supprimer le contact et $count';
  }

  @override
  String get rename => 'Renommer';

  @override
  String get renameParty => 'Renommer le contact';

  @override
  String renamedTo(String name) {
    return 'Renommé en $name';
  }

  @override
  String get renameFailed => 'Impossible de renommer. Veuillez réessayer.';

  @override
  String partyExistsTitle(String name) {
    return '« $name » existe déjà';
  }

  @override
  String partyExistsBody(String source, String target) {
    return 'Fusionner « $source » avec « $target » ? Tous ses échanges y seront déplacés.';
  }

  @override
  String get merge => 'Fusionner';

  @override
  String get mergeInto => 'Fusionner avec un autre contact';

  @override
  String get noMergeTarget =>
      'Il n’y a pas d’autre contact avec lequel fusionner.';

  @override
  String get mergeFailed => 'Impossible de fusionner. Veuillez réessayer.';

  @override
  String mergeTitle(String target) {
    return 'Fusionner avec « $target » ?';
  }

  @override
  String mergeBody(String interactions, String source, String target) {
    return '$interactions : déplacement de « $source » vers « $target », puis suppression de « $source ».';
  }

  @override
  String mergedInto(String name) {
    return 'Fusionné avec $name';
  }

  @override
  String mergePickTitle(String name) {
    return 'Fusionner « $name » avec…';
  }

  @override
  String get findParty => 'Trouver un contact';

  @override
  String get partyActions => 'Actions du contact';

  @override
  String get exportHistory => 'Exporter l’historique';

  @override
  String exportFormat(String format) {
    return 'Exporter en $format';
  }

  @override
  String get creatingPdf => 'Création du PDF…';

  @override
  String get historyExported => 'Historique exporté';

  @override
  String get exportHistoryFailed =>
      'Impossible d’exporter l’historique. Veuillez réessayer.';

  @override
  String get loadHistoryFailed =>
      'Impossible de charger l’historique. Veuillez réessayer.';

  @override
  String get loadingHistory => 'Chargement de l’historique';

  @override
  String get emptyHistory => 'Aucun échange avec ce contact';

  @override
  String get emptyHistoryBody =>
      'Les échanges notés avec ce contact, ou déplacés vers lui, apparaissent ici.';

  @override
  String get edit => 'Modifier';

  @override
  String undoNameClash(String name) {
    return 'Annulation impossible : un contact nommé « $name » existe maintenant.';
  }

  @override
  String get undoChanged =>
      'Annulation impossible : certaines de ces données ont changé depuis.';

  @override
  String get searchField => 'Rechercher dans les échanges';

  @override
  String get searching => 'Recherche en cours';

  @override
  String get searchTitle => 'Recherchez dans vos données';

  @override
  String get searchBody =>
      'Recherchez par contact, interlocuteur, résumé ou numéro de référence.';

  @override
  String get searchCleared =>
      'Recherche effacée. Saisissez du texte pour chercher à nouveau.';

  @override
  String get noMatches => 'Aucun résultat';

  @override
  String noMatchesBody(String query) {
    return 'Rien ne correspond à « $query ». Vérifiez l’orthographe ou essayez moins de mots.';
  }

  @override
  String get searchFailed => 'Recherche impossible. Veuillez réessayer.';

  @override
  String get searchMoreFailed => 'Impossible de charger plus de résultats.';

  @override
  String get loadingMoreResults => 'Chargement d’autres résultats';

  @override
  String get reminderTitle => 'Suivi à faire';

  @override
  String get reminderBody => 'Ouvrez My Little CRM pour voir les détails.';

  @override
  String get reminderGone => 'Ce suivi n’existe plus.';

  @override
  String get remindersOff =>
      'Les rappels sont désactivés. Autorisez les notifications pour être prévenu des suivis. Si vous les avez désactivées, réactivez-les dans Réglages.';

  @override
  String get notNow => 'Pas maintenant';

  @override
  String get allowNotifications => 'Autoriser les notifications';

  @override
  String get backupUnavailable =>
      'La sauvegarde et la restauration ne sont pas disponibles dans la démo.';

  @override
  String get backupNotice =>
      'La sauvegarde contient tout votre registre. Elle n’est PAS chiffrée : toute personne pouvant ouvrir le fichier peut lire vos données. Conservez-la en lieu sûr.';

  @override
  String get backupTitle => 'Tout sauvegarder ?';

  @override
  String get backupAction => 'Créer une sauvegarde non chiffrée';

  @override
  String get creatingBackup => 'Création de la sauvegarde…';

  @override
  String get saveBackup => 'Enregistrer la sauvegarde';

  @override
  String get backupSaved => 'Sauvegarde enregistrée (non chiffrée)';

  @override
  String get backupFailed =>
      'Impossible de créer la sauvegarde. Veuillez réessayer.';

  @override
  String get chooseBackup => 'Choisissez une sauvegarde My Little CRM';

  @override
  String get restoreFailed => 'Impossible de restaurer. Veuillez réessayer.';

  @override
  String get restoreTitle => 'Restaurer cette sauvegarde ?';

  @override
  String restoreBody(String when, String parties, String interactions) {
    return 'Sauvegarde du $when : $parties et $interactions.\n\nElle remplace tout le contenu de ce registre. Une copie du registre actuel est d’abord conservée.';
  }

  @override
  String get restoreAction => 'Remplacer et restaurer';

  @override
  String get restoring => 'Vérification et restauration…';

  @override
  String restored(String parties, String interactions) {
    return 'Restauration : $parties et $interactions';
  }

  @override
  String notRestored(String reason) {
    return 'Non restauré : $reason';
  }

  @override
  String get restoreUnchanged =>
      'Impossible de restaurer. Votre registre n’a pas été modifié.';

  @override
  String get notABackup => 'Ce fichier n’est pas une sauvegarde My Little CRM.';

  @override
  String get backupDamaged =>
      'Ce fichier de sauvegarde est incomplet ou endommagé.';

  @override
  String get backupNewer =>
      'Cette sauvegarde a été créée par une version plus récente de My Little CRM.';

  @override
  String get exportNotice =>
      'Le fichier contient tous les contacts et échanges en JSON lisible. Il n’est PAS chiffré : toute personne pouvant l’ouvrir peut lire vos données. Conservez-le en lieu sûr.';

  @override
  String get exportTitle => 'Tout exporter ?';

  @override
  String get exportAction => 'Exporter un fichier non chiffré';

  @override
  String get saveExport => 'Enregistrer l’export non chiffré';

  @override
  String exported(String parties, String interactions) {
    return 'Export : $parties et $interactions (non chiffré)';
  }

  @override
  String get exportFailed => 'Impossible d’exporter. Veuillez réessayer.';

  @override
  String get exportPdfTitle => 'Tout exporter en PDF ?';

  @override
  String get exportPdfAction => 'Créer le rapport PDF';

  @override
  String get creatingPdfReport => 'Création du rapport PDF…';

  @override
  String get createPdfFailed =>
      'Impossible de créer le PDF. Veuillez réessayer.';

  @override
  String get savePdfReport => 'Enregistrer le rapport PDF';

  @override
  String get savedPdfReport =>
      'Rapport PDF enregistré (non chiffré, non importable)';

  @override
  String get savePdfFailed =>
      'Impossible d’enregistrer le PDF. Veuillez réessayer.';

  @override
  String get chooseExport => 'Choisissez un fichier « Tout exporter »';

  @override
  String get importFailed => 'Impossible d’importer. Veuillez réessayer.';

  @override
  String get importTitle => 'Importer cet export ?';

  @override
  String importBody(String parties, String interactions) {
    return 'Ajouter $parties et $interactions à ce registre vide ?';
  }

  @override
  String get importAction => 'Importer';

  @override
  String imported(String parties, String interactions) {
    return 'Import : $parties et $interactions';
  }

  @override
  String get ledgerNotEmpty =>
      'L’import ne fonctionne que dans un registre vide. Supprimez d’abord les données existantes.';

  @override
  String get invalidJson => 'Ce fichier n’est pas un JSON valide.';

  @override
  String get notAnExport =>
      'Ce fichier n’est pas un fichier « Tout exporter » de My Little CRM.';

  @override
  String get exportNewer =>
      'Cet export a été créé par une version plus récente de My Little CRM.';

  @override
  String get saveHistory => 'Enregistrer l’historique des échanges';

  @override
  String get pdfUnsupportedText =>
      'Le PDF ne peut pas afficher correctement tous les caractères de cet historique. Choisissez JSON.';

  @override
  String pdfAffected(String names) {
    return 'Contacts concernés : $names.';
  }

  @override
  String pdfAndMore(String names, int count) {
    return '$names et $count autres';
  }

  @override
  String pdfTooLong(String name, int pages) {
    return 'L’historique de « $name » nécessite plus de $pages pages PDF ; aucun fichier n’a été enregistré. Choisissez JSON.';
  }

  @override
  String get pdfNotice =>
      'Ce PDF est un rapport lisible. Il n’est PAS chiffré : toute personne pouvant ouvrir le fichier peut lire vos données. Il ne peut pas être importé ; seul le fichier JSON « Tout exporter » peut l’être.';

  @override
  String get pdfReportTitle => 'My Little CRM - rapport du registre';

  @override
  String pdfGenerated(String when) {
    return 'Généré : $when';
  }

  @override
  String get pdfContents => 'Sommaire';

  @override
  String get pdfNoInteractions => 'Aucun échange noté.';

  @override
  String get pdfContact => 'Interlocuteur';

  @override
  String get pdfPhone => 'Numéro de téléphone';

  @override
  String get pdfEmail => 'Adresse e-mail';

  @override
  String get pdfReferences => 'Références';

  @override
  String get pdfCommitment => 'Engagement';

  @override
  String get pdfRecord => 'Enregistrement';

  @override
  String get pdfCreated => 'Créé';

  @override
  String get reminderChannel => 'Rappels de suivi';

  @override
  String get reminderChannelNote => 'Rappels lorsqu’un suivi arrive à échéance';
}
