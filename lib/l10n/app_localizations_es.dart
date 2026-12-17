// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class AppLocalizationsEs extends AppLocalizations {
  AppLocalizationsEs([String locale = 'es']) : super(locale);

  @override
  String get cancel => 'Cancelar';

  @override
  String get close => 'Cerrar';

  @override
  String get done => 'Listo';

  @override
  String get undo => 'Deshacer';

  @override
  String get undone => 'Deshecho';

  @override
  String get undoFailed => 'No se pudo deshacer. Inténtalo de nuevo.';

  @override
  String get retry => 'Reintentar';

  @override
  String get tryAgain => 'Intentar de nuevo';

  @override
  String get error => 'Error';

  @override
  String get loading => 'Cargando';

  @override
  String get openingRecords => 'Abriendo tus registros';

  @override
  String get startupFailed =>
      'My Little CRM no pudo abrir tus registros. No se ha modificado ni eliminado nada. Inténtalo de nuevo.';

  @override
  String get demoBanner =>
      'Modo de demostración: esta es una demostración temporal de My Little CRM. Los cambios que hagas se descartarán al recargar o cerrar esta página.';

  @override
  String get today => 'Hoy';

  @override
  String get yesterday => 'Ayer';

  @override
  String get tomorrow => 'Mañana';

  @override
  String get methodPhone => 'Teléfono';

  @override
  String get methodEmail => 'Correo electrónico';

  @override
  String get methodSms => 'SMS';

  @override
  String get methodLetter => 'Carta';

  @override
  String get methodChat => 'Chat';

  @override
  String get methodOther => 'Otro';

  @override
  String get statusOpen => 'Pendiente';

  @override
  String get statusCompleted => 'Completado';

  @override
  String get navInteractions => 'Interacciones';

  @override
  String get navFollowUps => 'Seguimientos';

  @override
  String get navParties => 'Contactos';

  @override
  String get navSearch => 'Buscar';

  @override
  String overdueCount(int count) {
    return '$count vencidos';
  }

  @override
  String followUpsOverdue(int count) {
    return 'Seguimientos, $count vencidos';
  }

  @override
  String get addInteraction => 'Añadir interacción';

  @override
  String addInteractionShortcut(String keys) {
    return 'Añadir interacción ($keys)';
  }

  @override
  String get moreOptions => 'Más opciones';

  @override
  String get selectPartyHint => 'Selecciona un contacto para ver su historial';

  @override
  String get selectInteractionHint =>
      'Selecciona una interacción para verla en el historial del contacto';

  @override
  String get keyboardShortcuts => 'Atajos de teclado';

  @override
  String shortcutRange(String first, String last) {
    return '$first a $last';
  }

  @override
  String get shortcutSections =>
      'Interacciones, Seguimientos, Contactos, Buscar';

  @override
  String get shortcutEscape =>
      'Cerrar el editor, borrar la búsqueda o la selección';

  @override
  String get menuExportJson => 'Exportar todo (JSON)';

  @override
  String get menuExportJsonNote => 'Sin cifrar';

  @override
  String get menuExportJsonLong => 'Exportar todo (JSON, sin cifrar)';

  @override
  String get menuExportPdf => 'Exportar todo (PDF)';

  @override
  String get menuExportPdfNote =>
      'Informe legible · sin cifrar, no se puede importar';

  @override
  String get menuExportPdfLong => 'Exportar todo (informe PDF)';

  @override
  String get menuImport => 'Importar una exportación';

  @override
  String get menuImportNote => 'Solo en un registro vacío';

  @override
  String get menuImportLong =>
      'Importar una exportación (solo en un registro vacío)';

  @override
  String get menuBackup => 'Hacer copia de seguridad…';

  @override
  String get menuBackupNote => 'Todo el registro · sin cifrar';

  @override
  String get menuBackupLong =>
      'Hacer copia de seguridad… (todo el registro, sin cifrar)';

  @override
  String get menuRestore => 'Restaurar copia de seguridad…';

  @override
  String get menuRestoreNote => 'Reemplaza este registro';

  @override
  String get menuRestoreLong =>
      'Restaurar copia de seguridad… (reemplaza este registro)';

  @override
  String get settings => 'Ajustes';

  @override
  String get settingsLanguage => 'Idioma';

  @override
  String get settingsLanguageSystem => 'Igual que el dispositivo';

  @override
  String get settingsAppearance => 'Apariencia';

  @override
  String get settingsAppearanceSystem => 'Sistema';

  @override
  String get settingsAppearanceLight => 'Claro';

  @override
  String get settingsAppearanceDark => 'Oscuro';

  @override
  String get settingsReminderDetails => 'Mostrar detalles en los recordatorios';

  @override
  String get settingsReminderDetailsNote => 'Nombre del contacto y resumen';

  @override
  String get settingsReminderHelp =>
      'Los recordatorios pueden aparecer en la pantalla de bloqueo. Si está desactivado, solo dicen «Seguimiento pendiente». Los que ya se han mostrado conservan su texto.';

  @override
  String get settingsSaveFailed =>
      'No se pudo guardar este ajuste. Se aplica hasta que se cierre la aplicación.';

  @override
  String settingsVersion(String version) {
    return 'Versión $version';
  }

  @override
  String get settingsAbout => 'Acerca de';

  @override
  String get settingsLegal => 'Información legal';

  @override
  String get openSourceLicences => 'Licencias de código abierto';

  @override
  String get searchLicences => 'Buscar licencias';

  @override
  String get clearSearch => 'Borrar búsqueda';

  @override
  String get loadingLicences => 'Cargando licencias';

  @override
  String get loadLicencesFailed =>
      'No se pudieron cargar las licencias. Inténtalo de nuevo.';

  @override
  String licenceCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count avisos',
      one: '1 aviso',
    );
    return '$_temp0';
  }

  @override
  String get contactSupport => 'Contactar con soporte';

  @override
  String contactSupportFailed(String email) {
    return 'No se pudo abrir una aplicación de correo. Escribe a $email.';
  }

  @override
  String get newInteraction => 'Nueva interacción';

  @override
  String get editInteraction => 'Editar interacción';

  @override
  String get partyField => 'Empresa o persona';

  @override
  String get partyFieldHelp =>
      'Cámbialo para mover la interacción a otro contacto';

  @override
  String get partyRequired => 'Introduce una empresa o persona';

  @override
  String get summaryField => '¿De qué se habló?';

  @override
  String get summaryRequired => 'Introduce un resumen de la conversación';

  @override
  String get methodField => 'Medio';

  @override
  String get contactField => 'Persona de contacto (opcional)';

  @override
  String get phoneField => 'Número de teléfono (opcional)';

  @override
  String get emailField => 'Correo electrónico (opcional)';

  @override
  String get referencesField => 'Números de referencia (separados por comas)';

  @override
  String get commitmentField => 'Acuerdo o promesa (opcional)';

  @override
  String occurredAt(String when) {
    return 'Ocurrió: $when';
  }

  @override
  String get futureDateHint =>
      'Esta fecha es futura. Puedes guardarla de todos modos.';

  @override
  String get addFollowUpDate => 'Añadir fecha de seguimiento';

  @override
  String followUpAt(String when) {
    return 'Seguimiento: $when';
  }

  @override
  String get changeDueTime => 'Cambiar hora';

  @override
  String get addDueTime => 'Añadir hora (opcional)';

  @override
  String get removeTime => 'Quitar hora';

  @override
  String get removeFollowUp => 'Quitar seguimiento';

  @override
  String get followUpBeforeHint =>
      'El seguimiento es anterior a la fecha de la interacción.';

  @override
  String get noTimeHint => 'Sin hora, vence al final de ese día.';

  @override
  String get completedHint =>
      'Este seguimiento está completado. Elige una fecha para reabrirlo.';

  @override
  String get saveInteraction => 'Guardar interacción';

  @override
  String get deleteInteraction => 'Eliminar interacción';

  @override
  String get save => 'Guardar';

  @override
  String get followUp => 'Seguimiento';

  @override
  String get discardTitle => '¿Descartar los cambios?';

  @override
  String get discardBody =>
      'Los cambios de esta interacción no se han guardado.';

  @override
  String get keepEditing => 'Seguir editando';

  @override
  String get discard => 'Descartar';

  @override
  String get saveFailed => 'No se pudo guardar. Inténtalo de nuevo.';

  @override
  String get interactionGone =>
      'Esta interacción se eliminó, así que el cambio no se guardó.';

  @override
  String get deleteInteractionTitle => '¿Eliminar esta interacción?';

  @override
  String get deleteInteractionBody =>
      'Se quitará del historial del contacto y de la búsqueda.';

  @override
  String get delete => 'Eliminar';

  @override
  String get interactionDeleted => 'Interacción eliminada';

  @override
  String get restoreInteractionFailed => 'No se pudo restaurar la interacción.';

  @override
  String get deleteFailed => 'No se pudo eliminar. Inténtalo de nuevo.';

  @override
  String get attachments => 'Archivos adjuntos';

  @override
  String get attachFile => 'Adjuntar archivos';

  @override
  String attachmentTooLarge(String name) {
    return '$name supera los 25 MB, así que no se adjuntó.';
  }

  @override
  String get attachFailed =>
      'No se pudo adjuntar el archivo. Inténtalo de nuevo.';

  @override
  String attachmentOpen(String name) {
    return 'Abrir $name';
  }

  @override
  String attachmentOpenFailed(String name) {
    return 'No se pudo abrir $name. Prueba a guardar una copia.';
  }

  @override
  String attachmentSaveCopy(String name) {
    return 'Guardar una copia de $name';
  }

  @override
  String attachmentSaved(String name) {
    return 'Se guardó una copia de $name';
  }

  @override
  String get attachmentSaveFailed =>
      'No se pudo guardar el archivo. Inténtalo de nuevo.';

  @override
  String attachmentRemove(String name) {
    return 'Quitar $name';
  }

  @override
  String attachmentCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count archivos adjuntos',
      one: '1 archivo adjunto',
    );
    return '$_temp0';
  }

  @override
  String get attachmentMissing => 'Un archivo adjunto ya no está disponible.';

  @override
  String get exportNoAttachments =>
      'Los archivos adjuntos no se incluyen. Usa «Hacer copia de seguridad…» para conservarlos.';

  @override
  String interactionCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count interacciones',
      one: '1 interacción',
    );
    return '$_temp0';
  }

  @override
  String partyCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count contactos',
      one: '1 contacto',
    );
    return '$_temp0';
  }

  @override
  String get loadingInteractions => 'Cargando interacciones';

  @override
  String get loadInteractionsFailed =>
      'No se pudieron cargar las interacciones. Inténtalo de nuevo.';

  @override
  String get noInteractionsYet => 'Aún no hay interacciones';

  @override
  String get noInteractionsYetBody =>
      'Registra una llamada, un correo o una visita, con las promesas o seguimientos que hayan surgido.';

  @override
  String get loadMoreFailed => 'No se pudo cargar más';

  @override
  String get loadingMoreInteractions => 'Cargando más interacciones';

  @override
  String followUpCompletedDue(String when) {
    return 'Seguimiento completado (vencía: $when)';
  }

  @override
  String followUpOverdueDue(String when) {
    return 'Seguimiento vencido (vencía: $when)';
  }

  @override
  String followUpDue(String when) {
    return 'Seguimiento para: $when';
  }

  @override
  String get overdue => 'Vencidos';

  @override
  String get dueToday => 'Para hoy';

  @override
  String get upcoming => 'Próximos';

  @override
  String sectionCount(String section, int count) {
    return '$section ($count)';
  }

  @override
  String overdueWasDue(String when) {
    return 'Vencido · vencía: $when';
  }

  @override
  String dueAt(String when) {
    return 'Vence: $when';
  }

  @override
  String completedWasDue(String when) {
    return 'Completado · vencía: $when';
  }

  @override
  String get completeFollowUp => 'Completar seguimiento';

  @override
  String get reopenFollowUp => 'Reabrir seguimiento';

  @override
  String get completeFailed =>
      'No se pudo completar el seguimiento. Inténtalo de nuevo.';

  @override
  String get reopenFailed =>
      'No se pudo reabrir el seguimiento. Inténtalo de nuevo.';

  @override
  String completedSummary(String summary) {
    return 'Completado: $summary';
  }

  @override
  String get followUpConflict =>
      'Este seguimiento se modificó o eliminó mientras tanto. No se ha cambiado nada.';

  @override
  String get loadFollowUpsFailed =>
      'No se pudieron cargar los seguimientos. Inténtalo de nuevo.';

  @override
  String get loadingFollowUps => 'Cargando seguimientos';

  @override
  String get noFollowUps => 'No hay seguimientos pendientes';

  @override
  String get noFollowUpsBody =>
      'Estás al día. Los seguimientos que añadas a una interacción aparecen aquí, agrupados por fecha.';

  @override
  String get unknownParty => 'Contacto desconocido';

  @override
  String recentlyCompleted(int count) {
    return 'Completados recientemente ($count)';
  }

  @override
  String get filterParties => 'Filtrar contactos';

  @override
  String get clearFilter => 'Borrar filtro';

  @override
  String get loadPartiesFailed =>
      'No se pudieron cargar los contactos. Inténtalo de nuevo.';

  @override
  String get loadingParties => 'Cargando contactos';

  @override
  String get noPartiesYet => 'Aún no hay contactos';

  @override
  String get noPartiesYetBody =>
      'Un contacto es una empresa o persona con la que tratas. Aparece aquí cuando registras una interacción.';

  @override
  String noPartiesMatch(String filter) {
    return 'Ningún contacto coincide con «$filter».';
  }

  @override
  String lastContact(String when) {
    return 'Último contacto: $when';
  }

  @override
  String get noInteractions => 'Sin interacciones';

  @override
  String deleteNamed(String name) {
    return 'Eliminar $name';
  }

  @override
  String deletePartyTitle(String name) {
    return '¿Eliminar «$name»?';
  }

  @override
  String get deleteEmptyPartyBody =>
      'Este contacto no tiene interacciones. Esta acción no se puede deshacer.';

  @override
  String get deleteParty => 'Eliminar contacto';

  @override
  String partyKept(String name) {
    return '$name ahora tiene interacciones, así que se conservó.';
  }

  @override
  String deletedNamed(String name) {
    return 'Se eliminó $name';
  }

  @override
  String get deletePartyEmptyUndo =>
      'Este contacto no tiene interacciones. Puedes deshacerlo durante unos segundos.';

  @override
  String deletePartyUndo(String interactions) {
    return 'También se eliminan $interactions. Puedes deshacerlo durante unos segundos.';
  }

  @override
  String deletePartyAnd(String count) {
    return 'Eliminar contacto y $count';
  }

  @override
  String get rename => 'Cambiar nombre';

  @override
  String get renameParty => 'Cambiar nombre del contacto';

  @override
  String renamedTo(String name) {
    return 'Nombre cambiado a $name';
  }

  @override
  String get renameFailed =>
      'No se pudo cambiar el nombre. Inténtalo de nuevo.';

  @override
  String partyExistsTitle(String name) {
    return '«$name» ya existe';
  }

  @override
  String partyExistsBody(String source, String target) {
    return '¿Quieres combinar «$source» con «$target»? Todas sus interacciones se moverán allí.';
  }

  @override
  String get merge => 'Combinar';

  @override
  String get mergeInto => 'Combinar con otro contacto';

  @override
  String get noMergeTarget => 'No hay otro contacto con el que combinar.';

  @override
  String get mergeFailed => 'No se pudo combinar. Inténtalo de nuevo.';

  @override
  String mergeTitle(String target) {
    return '¿Combinar con «$target»?';
  }

  @override
  String mergeBody(String interactions, String source, String target) {
    return '$interactions: se moverán de «$source» a «$target», y «$source» se eliminará.';
  }

  @override
  String mergedInto(String name) {
    return 'Combinado con $name';
  }

  @override
  String mergePickTitle(String name) {
    return 'Combinar «$name» con…';
  }

  @override
  String get findParty => 'Buscar un contacto';

  @override
  String get partyActions => 'Acciones del contacto';

  @override
  String get exportHistory => 'Exportar historial';

  @override
  String exportFormat(String format) {
    return 'Exportar $format';
  }

  @override
  String get creatingPdf => 'Creando PDF…';

  @override
  String get historyExported => 'Historial exportado';

  @override
  String get exportHistoryFailed =>
      'No se pudo exportar el historial. Inténtalo de nuevo.';

  @override
  String get loadHistoryFailed =>
      'No se pudo cargar el historial. Inténtalo de nuevo.';

  @override
  String get loadingHistory => 'Cargando historial';

  @override
  String get emptyHistory => 'No hay interacciones con este contacto';

  @override
  String get emptyHistoryBody =>
      'Aquí aparecen las interacciones registradas con este contacto o movidas a él.';

  @override
  String get edit => 'Editar';

  @override
  String undoNameClash(String name) {
    return 'No se puede deshacer: ya existe un contacto llamado «$name».';
  }

  @override
  String get undoChanged =>
      'No se puede deshacer: algunos de estos registros han cambiado.';

  @override
  String get searchField => 'Buscar conversaciones';

  @override
  String get searching => 'Buscando';

  @override
  String get searchTitle => 'Busca en tus registros';

  @override
  String get searchBody =>
      'Busca por empresa o persona, interlocutor, resumen o número de referencia.';

  @override
  String get searchCleared => 'Búsqueda borrada. Escribe para buscar de nuevo.';

  @override
  String get noMatches => 'Sin resultados';

  @override
  String noMatchesBody(String query) {
    return 'Nada coincide con «$query». Revisa la ortografía o prueba con menos palabras.';
  }

  @override
  String get searchFailed => 'No se pudo buscar. Inténtalo de nuevo.';

  @override
  String get searchMoreFailed => 'No se pudieron cargar más resultados.';

  @override
  String get loadingMoreResults => 'Cargando más resultados';

  @override
  String get reminderTitle => 'Seguimiento pendiente';

  @override
  String get reminderBody => 'Abre My Little CRM para ver los detalles.';

  @override
  String get reminderGone => 'Ese seguimiento ya no existe.';

  @override
  String get remindersOff =>
      'Los recordatorios están desactivados. Permite las notificaciones para recibir avisos de los seguimientos. Si las desactivaste, vuelve a activarlas en Ajustes.';

  @override
  String get notNow => 'Ahora no';

  @override
  String get allowNotifications => 'Permitir notificaciones';

  @override
  String get backupUnavailable =>
      'La copia de seguridad y la restauración no están disponibles en la demostración.';

  @override
  String get backupNotice =>
      'La copia contiene todo tu registro. NO está cifrada: cualquiera que pueda abrir el archivo podrá leer tus datos. Guárdala en un lugar de confianza.';

  @override
  String get backupTitle => '¿Hacer copia de seguridad de todo?';

  @override
  String get backupAction => 'Crear copia sin cifrar';

  @override
  String get creatingBackup => 'Creando copia de seguridad…';

  @override
  String get saveBackup => 'Guardar copia de seguridad';

  @override
  String get backupSaved => 'Copia de seguridad guardada (sin cifrar)';

  @override
  String get backupFailed =>
      'No se pudo crear la copia de seguridad. Inténtalo de nuevo.';

  @override
  String get chooseBackup => 'Elige una copia de seguridad de My Little CRM';

  @override
  String get restoreFailed => 'No se pudo restaurar. Inténtalo de nuevo.';

  @override
  String get restoreTitle => '¿Restaurar esta copia de seguridad?';

  @override
  String restoreBody(String when, String parties, String interactions) {
    return 'Copia del $when: $parties y $interactions.\n\nReemplaza todo lo que hay en este registro. Antes se guarda una copia del registro actual.';
  }

  @override
  String get restoreAction => 'Reemplazar y restaurar';

  @override
  String get restoring => 'Comprobando y restaurando…';

  @override
  String restored(String parties, String interactions) {
    return 'Restaurado: $parties y $interactions';
  }

  @override
  String notRestored(String reason) {
    return 'No se restauró: $reason';
  }

  @override
  String get restoreUnchanged =>
      'No se pudo restaurar. Tu registro no ha cambiado.';

  @override
  String get notABackup =>
      'Este archivo no es una copia de seguridad de My Little CRM.';

  @override
  String get backupDamaged => 'Este archivo de copia está incompleto o dañado.';

  @override
  String get backupNewer =>
      'Esta copia se creó con una versión más reciente de My Little CRM.';

  @override
  String get exportNotice =>
      'El archivo contiene todos los contactos e interacciones en JSON legible. NO está cifrado: cualquiera que pueda abrirlo podrá leer tus datos. Guárdalo en un lugar de confianza.';

  @override
  String get exportTitle => '¿Exportar todo?';

  @override
  String get exportAction => 'Exportar archivo sin cifrar';

  @override
  String get saveExport => 'Guardar exportación sin cifrar';

  @override
  String exported(String parties, String interactions) {
    return 'Exportado: $parties y $interactions (sin cifrar)';
  }

  @override
  String get exportFailed => 'No se pudo exportar. Inténtalo de nuevo.';

  @override
  String get exportPdfTitle => '¿Exportar todo en PDF?';

  @override
  String get exportPdfAction => 'Crear informe PDF';

  @override
  String get creatingPdfReport => 'Creando informe PDF…';

  @override
  String get createPdfFailed => 'No se pudo crear el PDF. Inténtalo de nuevo.';

  @override
  String get savePdfReport => 'Guardar informe PDF';

  @override
  String get savedPdfReport =>
      'Informe PDF guardado (sin cifrar, no se puede importar)';

  @override
  String get savePdfFailed => 'No se pudo guardar el PDF. Inténtalo de nuevo.';

  @override
  String get chooseExport => 'Elige un archivo de «Exportar todo»';

  @override
  String get importFailed => 'No se pudo importar. Inténtalo de nuevo.';

  @override
  String get importTitle => '¿Importar esta exportación?';

  @override
  String importBody(String parties, String interactions) {
    return '¿Añadir $parties y $interactions a este registro vacío?';
  }

  @override
  String get importAction => 'Importar';

  @override
  String imported(String parties, String interactions) {
    return 'Importado: $parties y $interactions';
  }

  @override
  String get ledgerNotEmpty =>
      'Solo se puede importar en un registro vacío. Elimina antes los datos existentes.';

  @override
  String get invalidJson => 'Este archivo no es un JSON válido.';

  @override
  String get notAnExport =>
      'Este archivo no es un archivo «Exportar todo» de My Little CRM.';

  @override
  String get exportNewer =>
      'Esta exportación se creó con una versión más reciente de My Little CRM.';

  @override
  String get saveHistory => 'Guardar historial de comunicaciones';

  @override
  String get pdfUnsupportedText =>
      'El PDF no puede mostrar correctamente todos los caracteres de este historial. Elige JSON.';

  @override
  String pdfAffected(String names) {
    return 'Contactos afectados: $names.';
  }

  @override
  String pdfAndMore(String names, int count) {
    return '$names y $count más';
  }

  @override
  String pdfTooLong(String name, int pages) {
    return 'El historial de «$name» necesita más de $pages páginas PDF, así que no se guardó ningún archivo. Elige JSON.';
  }

  @override
  String get pdfNotice =>
      'Este PDF es un informe legible. NO está cifrado: cualquiera que pueda abrir el archivo podrá leer tus datos. No se puede importar; solo se puede importar el archivo JSON de «Exportar todo».';

  @override
  String get pdfReportTitle => 'My Little CRM - informe del registro';

  @override
  String pdfGenerated(String when) {
    return 'Generado: $when';
  }

  @override
  String get pdfContents => 'Índice';

  @override
  String get pdfNoInteractions => 'No hay interacciones registradas.';

  @override
  String get pdfContact => 'Interlocutor';

  @override
  String get pdfPhone => 'Número de teléfono';

  @override
  String get pdfEmail => 'Correo electrónico';

  @override
  String get pdfReferences => 'Referencias';

  @override
  String get pdfCommitment => 'Compromiso';

  @override
  String get pdfRecord => 'Registro';

  @override
  String get pdfCreated => 'Creado';

  @override
  String get reminderChannel => 'Recordatorios de seguimiento';

  @override
  String get reminderChannelNote => 'Recordatorios cuando vence un seguimiento';
}
