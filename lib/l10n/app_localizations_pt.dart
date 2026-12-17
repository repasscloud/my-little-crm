// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Portuguese (`pt`).
class AppLocalizationsPt extends AppLocalizations {
  AppLocalizationsPt([String locale = 'pt']) : super(locale);

  @override
  String get cancel => 'Cancelar';

  @override
  String get close => 'Fechar';

  @override
  String get done => 'Concluído';

  @override
  String get undo => 'Desfazer';

  @override
  String get undone => 'Desfeito';

  @override
  String get undoFailed => 'Não foi possível desfazer. Tente novamente.';

  @override
  String get retry => 'Tentar novamente';

  @override
  String get tryAgain => 'Tentar novamente';

  @override
  String get error => 'Erro';

  @override
  String get loading => 'Carregando';

  @override
  String get openingRecords => 'Abrindo seus registros';

  @override
  String get startupFailed =>
      'O My Little CRM não conseguiu abrir seus registros. Nada foi alterado nem excluído. Tente novamente.';

  @override
  String get demoBanner =>
      'Modo de demonstração: esta é uma demonstração temporária do My Little CRM. Suas alterações serão descartadas quando você atualizar ou fechar esta página.';

  @override
  String get today => 'Hoje';

  @override
  String get yesterday => 'Ontem';

  @override
  String get tomorrow => 'Amanhã';

  @override
  String get methodPhone => 'Telefone';

  @override
  String get methodEmail => 'E-mail';

  @override
  String get methodSms => 'SMS';

  @override
  String get methodLetter => 'Carta';

  @override
  String get methodChat => 'Chat';

  @override
  String get methodOther => 'Outro';

  @override
  String get statusOpen => 'Em aberto';

  @override
  String get statusCompleted => 'Concluído';

  @override
  String get navInteractions => 'Interações';

  @override
  String get navFollowUps => 'Acompanhamentos';

  @override
  String get navParties => 'Contatos';

  @override
  String get navSearch => 'Buscar';

  @override
  String overdueCount(int count) {
    return '$count atrasados';
  }

  @override
  String followUpsOverdue(int count) {
    return 'Acompanhamentos, $count atrasados';
  }

  @override
  String get addInteraction => 'Adicionar interação';

  @override
  String addInteractionShortcut(String keys) {
    return 'Adicionar interação ($keys)';
  }

  @override
  String get moreOptions => 'Mais opções';

  @override
  String get selectPartyHint => 'Selecione um contato para ver o histórico';

  @override
  String get selectInteractionHint =>
      'Selecione uma interação para vê-la no histórico do contato';

  @override
  String get keyboardShortcuts => 'Atalhos de teclado';

  @override
  String shortcutRange(String first, String last) {
    return '$first a $last';
  }

  @override
  String get shortcutSections =>
      'Interações, Acompanhamentos, Contatos, Buscar';

  @override
  String get shortcutEscape => 'Fechar o editor, limpar a busca ou a seleção';

  @override
  String get menuExportJson => 'Exportar tudo (JSON)';

  @override
  String get menuExportJsonNote => 'Sem criptografia';

  @override
  String get menuExportJsonLong => 'Exportar tudo (JSON, sem criptografia)';

  @override
  String get menuExportPdf => 'Exportar tudo (PDF)';

  @override
  String get menuExportPdfNote =>
      'Relatório legível · sem criptografia, não importável';

  @override
  String get menuExportPdfLong => 'Exportar tudo (relatório PDF)';

  @override
  String get menuImport => 'Importar uma exportação';

  @override
  String get menuImportNote => 'Somente em um registro vazio';

  @override
  String get menuImportLong =>
      'Importar uma exportação (somente registro vazio)';

  @override
  String get menuBackup => 'Fazer backup…';

  @override
  String get menuBackupNote => 'Registro completo · sem criptografia';

  @override
  String get menuBackupLong =>
      'Fazer backup… (registro completo, sem criptografia)';

  @override
  String get menuRestore => 'Restaurar backup…';

  @override
  String get menuRestoreNote => 'Substitui este registro';

  @override
  String get menuRestoreLong => 'Restaurar backup… (substitui este registro)';

  @override
  String get settings => 'Configurações';

  @override
  String get settingsLanguage => 'Idioma';

  @override
  String get settingsLanguageSystem => 'Igual ao dispositivo';

  @override
  String get settingsAppearance => 'Aparência';

  @override
  String get settingsAppearanceSystem => 'Sistema';

  @override
  String get settingsAppearanceLight => 'Claro';

  @override
  String get settingsAppearanceDark => 'Escuro';

  @override
  String get settingsReminderDetails => 'Mostrar detalhes nos lembretes';

  @override
  String get settingsReminderDetailsNote => 'Nome do contato e resumo';

  @override
  String get settingsReminderHelp =>
      'Os lembretes podem aparecer na tela de bloqueio. Quando desativado, eles dizem apenas \"Acompanhamento pendente\". Os lembretes já exibidos mantêm o texto.';

  @override
  String get settingsSaveFailed =>
      'Não foi possível salvar esta configuração. Ela vale até o app ser fechado.';

  @override
  String settingsVersion(String version) {
    return 'Versão $version';
  }

  @override
  String get settingsAbout => 'Sobre';

  @override
  String get settingsLegal => 'Informações legais';

  @override
  String get openSourceLicences => 'Licenças de código aberto';

  @override
  String get searchLicences => 'Buscar licenças';

  @override
  String get clearSearch => 'Limpar busca';

  @override
  String get loadingLicences => 'Carregando licenças';

  @override
  String get loadLicencesFailed =>
      'Não foi possível carregar as licenças. Tente novamente.';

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
  String get contactSupport => 'Falar com o suporte';

  @override
  String contactSupportFailed(String email) {
    return 'Não foi possível abrir um app de e-mail. Escreva para $email.';
  }

  @override
  String get newInteraction => 'Nova interação';

  @override
  String get editInteraction => 'Editar interação';

  @override
  String get partyField => 'Empresa ou pessoa';

  @override
  String get partyFieldHelp =>
      'Altere para mover a interação para outro contato';

  @override
  String get partyRequired => 'Informe uma empresa ou pessoa';

  @override
  String get summaryField => 'O que foi conversado?';

  @override
  String get summaryRequired => 'Informe um resumo da conversa';

  @override
  String get methodField => 'Meio';

  @override
  String get contactField => 'Nome do atendente (opcional)';

  @override
  String get phoneField => 'Número de telefone (opcional)';

  @override
  String get emailField => 'Endereço de e-mail (opcional)';

  @override
  String get referencesField =>
      'Números de referência (separados por vírgulas)';

  @override
  String get commitmentField => 'Acordo ou promessa (opcional)';

  @override
  String occurredAt(String when) {
    return 'Ocorreu: $when';
  }

  @override
  String get futureDateHint =>
      'Esta data está no futuro. Você ainda pode salvá-la.';

  @override
  String get addFollowUpDate => 'Adicionar data de acompanhamento';

  @override
  String followUpAt(String when) {
    return 'Acompanhamento: $when';
  }

  @override
  String get changeDueTime => 'Alterar horário';

  @override
  String get addDueTime => 'Adicionar horário (opcional)';

  @override
  String get removeTime => 'Remover horário';

  @override
  String get removeFollowUp => 'Remover acompanhamento';

  @override
  String get followUpBeforeHint =>
      'O acompanhamento é anterior à data da interação.';

  @override
  String get noTimeHint => 'Sem horário, vence no fim do dia.';

  @override
  String get completedHint =>
      'Este acompanhamento foi concluído. Escolha uma data para reabri-lo.';

  @override
  String get saveInteraction => 'Salvar interação';

  @override
  String get deleteInteraction => 'Excluir interação';

  @override
  String get save => 'Salvar';

  @override
  String get followUp => 'Acompanhamento';

  @override
  String get discardTitle => 'Descartar alterações?';

  @override
  String get discardBody => 'Suas alterações nesta interação não foram salvas.';

  @override
  String get keepEditing => 'Continuar editando';

  @override
  String get discard => 'Descartar';

  @override
  String get saveFailed => 'Não foi possível salvar. Tente novamente.';

  @override
  String get interactionGone =>
      'Esta interação foi excluída, por isso a alteração não foi salva.';

  @override
  String get deleteInteractionTitle => 'Excluir esta interação?';

  @override
  String get deleteInteractionBody =>
      'Ela será removida do histórico do contato e da busca.';

  @override
  String get delete => 'Excluir';

  @override
  String get interactionDeleted => 'Interação excluída';

  @override
  String get restoreInteractionFailed =>
      'Não foi possível restaurar a interação.';

  @override
  String get deleteFailed => 'Não foi possível excluir. Tente novamente.';

  @override
  String get attachments => 'Anexos';

  @override
  String get attachFile => 'Anexar arquivos';

  @override
  String attachmentTooLarge(String name) {
    return '$name tem mais de 25 MB e não foi anexado.';
  }

  @override
  String get attachFailed =>
      'Não foi possível anexar o arquivo. Tente novamente.';

  @override
  String attachmentOpen(String name) {
    return 'Abrir $name';
  }

  @override
  String attachmentOpenFailed(String name) {
    return 'Não foi possível abrir $name. Tente salvar uma cópia.';
  }

  @override
  String attachmentSaveCopy(String name) {
    return 'Salvar uma cópia de $name';
  }

  @override
  String attachmentSaved(String name) {
    return 'Cópia de $name salva';
  }

  @override
  String get attachmentSaveFailed =>
      'Não foi possível salvar o arquivo. Tente novamente.';

  @override
  String attachmentRemove(String name) {
    return 'Remover $name';
  }

  @override
  String attachmentCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count anexos',
      one: '1 anexo',
    );
    return '$_temp0';
  }

  @override
  String get attachmentMissing =>
      'Um arquivo anexado não está mais disponível.';

  @override
  String get exportNoAttachments =>
      'Os arquivos anexados não são incluídos. Use \"Fazer backup…\" para guardá-los.';

  @override
  String interactionCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count interações',
      one: '1 interação',
    );
    return '$_temp0';
  }

  @override
  String partyCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count contatos',
      one: '1 contato',
    );
    return '$_temp0';
  }

  @override
  String get loadingInteractions => 'Carregando interações';

  @override
  String get loadInteractionsFailed =>
      'Não foi possível carregar as interações. Tente novamente.';

  @override
  String get noInteractionsYet => 'Nenhuma interação ainda';

  @override
  String get noInteractionsYetBody =>
      'Registre uma ligação, um e-mail ou uma visita, com as promessas ou acompanhamentos que surgiram.';

  @override
  String get loadMoreFailed => 'Não foi possível carregar mais';

  @override
  String get loadingMoreInteractions => 'Carregando mais interações';

  @override
  String followUpCompletedDue(String when) {
    return 'Acompanhamento concluído (prazo: $when)';
  }

  @override
  String followUpOverdueDue(String when) {
    return 'Acompanhamento atrasado (prazo: $when)';
  }

  @override
  String followUpDue(String when) {
    return 'Acompanhamento para: $when';
  }

  @override
  String get overdue => 'Atrasados';

  @override
  String get dueToday => 'Para hoje';

  @override
  String get upcoming => 'Próximos';

  @override
  String sectionCount(String section, int count) {
    return '$section ($count)';
  }

  @override
  String overdueWasDue(String when) {
    return 'Atrasado · prazo: $when';
  }

  @override
  String dueAt(String when) {
    return 'Prazo: $when';
  }

  @override
  String completedWasDue(String when) {
    return 'Concluído · prazo: $when';
  }

  @override
  String get completeFollowUp => 'Concluir acompanhamento';

  @override
  String get reopenFollowUp => 'Reabrir acompanhamento';

  @override
  String get completeFailed =>
      'Não foi possível concluir o acompanhamento. Tente novamente.';

  @override
  String get reopenFailed =>
      'Não foi possível reabrir o acompanhamento. Tente novamente.';

  @override
  String completedSummary(String summary) {
    return 'Concluído: $summary';
  }

  @override
  String get followUpConflict =>
      'Este acompanhamento foi alterado ou excluído nesse meio-tempo. Nada foi alterado.';

  @override
  String get loadFollowUpsFailed =>
      'Não foi possível carregar os acompanhamentos. Tente novamente.';

  @override
  String get loadingFollowUps => 'Carregando acompanhamentos';

  @override
  String get noFollowUps => 'Nenhum acompanhamento pendente';

  @override
  String get noFollowUpsBody =>
      'Você está em dia. Os acompanhamentos adicionados a uma interação aparecem aqui, agrupados por prazo.';

  @override
  String get unknownParty => 'Contato desconhecido';

  @override
  String recentlyCompleted(int count) {
    return 'Concluídos recentemente ($count)';
  }

  @override
  String get filterParties => 'Filtrar contatos';

  @override
  String get clearFilter => 'Limpar filtro';

  @override
  String get loadPartiesFailed =>
      'Não foi possível carregar os contatos. Tente novamente.';

  @override
  String get loadingParties => 'Carregando contatos';

  @override
  String get noPartiesYet => 'Nenhum contato ainda';

  @override
  String get noPartiesYetBody =>
      'Um contato é uma empresa ou pessoa com quem você lida. Ele aparece aqui quando você registra uma interação.';

  @override
  String noPartiesMatch(String filter) {
    return 'Nenhum contato corresponde a \"$filter\".';
  }

  @override
  String lastContact(String when) {
    return 'Último contato: $when';
  }

  @override
  String get noInteractions => 'Nenhuma interação';

  @override
  String deleteNamed(String name) {
    return 'Excluir $name';
  }

  @override
  String deletePartyTitle(String name) {
    return 'Excluir \"$name\"?';
  }

  @override
  String get deleteEmptyPartyBody =>
      'Este contato não tem interações. Isso não pode ser desfeito.';

  @override
  String get deleteParty => 'Excluir contato';

  @override
  String partyKept(String name) {
    return '$name agora tem interações, por isso foi mantido.';
  }

  @override
  String deletedNamed(String name) {
    return '$name excluído';
  }

  @override
  String get deletePartyEmptyUndo =>
      'Este contato não tem interações. Você pode desfazer por alguns segundos.';

  @override
  String deletePartyUndo(String interactions) {
    return 'Isso também exclui $interactions. Você pode desfazer por alguns segundos.';
  }

  @override
  String deletePartyAnd(String count) {
    return 'Excluir contato e $count';
  }

  @override
  String get rename => 'Renomear';

  @override
  String get renameParty => 'Renomear contato';

  @override
  String renamedTo(String name) {
    return 'Renomeado para $name';
  }

  @override
  String get renameFailed => 'Não foi possível renomear. Tente novamente.';

  @override
  String partyExistsTitle(String name) {
    return '\"$name\" já existe';
  }

  @override
  String partyExistsBody(String source, String target) {
    return 'Mesclar \"$source\" com \"$target\"? Todas as interações serão movidas para lá.';
  }

  @override
  String get merge => 'Mesclar';

  @override
  String get mergeInto => 'Mesclar com outro contato';

  @override
  String get noMergeTarget => 'Não há outro contato para mesclar.';

  @override
  String get mergeFailed => 'Não foi possível mesclar. Tente novamente.';

  @override
  String mergeTitle(String target) {
    return 'Mesclar com \"$target\"?';
  }

  @override
  String mergeBody(String interactions, String source, String target) {
    return '$interactions: serão movidas de \"$source\" para \"$target\", e \"$source\" será removido.';
  }

  @override
  String mergedInto(String name) {
    return 'Mesclado com $name';
  }

  @override
  String mergePickTitle(String name) {
    return 'Mesclar \"$name\" com…';
  }

  @override
  String get findParty => 'Encontrar um contato';

  @override
  String get partyActions => 'Ações do contato';

  @override
  String get exportHistory => 'Exportar histórico';

  @override
  String exportFormat(String format) {
    return 'Exportar $format';
  }

  @override
  String get creatingPdf => 'Criando PDF…';

  @override
  String get historyExported => 'Histórico exportado';

  @override
  String get exportHistoryFailed =>
      'Não foi possível exportar o histórico. Tente novamente.';

  @override
  String get loadHistoryFailed =>
      'Não foi possível carregar o histórico. Tente novamente.';

  @override
  String get loadingHistory => 'Carregando histórico';

  @override
  String get emptyHistory => 'Nenhuma interação com este contato';

  @override
  String get emptyHistoryBody =>
      'As interações registradas com este contato, ou movidas para ele, aparecem aqui.';

  @override
  String get edit => 'Editar';

  @override
  String undoNameClash(String name) {
    return 'Não é possível desfazer: agora existe um contato chamado \"$name\".';
  }

  @override
  String get undoChanged =>
      'Não é possível desfazer: alguns destes registros mudaram desde então.';

  @override
  String get searchField => 'Buscar conversas';

  @override
  String get searching => 'Buscando';

  @override
  String get searchTitle => 'Busque em seus registros';

  @override
  String get searchBody =>
      'Busque por contato, atendente, resumo ou número de referência.';

  @override
  String get searchCleared => 'Busca limpa. Digite para buscar novamente.';

  @override
  String get noMatches => 'Nenhum resultado';

  @override
  String noMatchesBody(String query) {
    return 'Nada corresponde a \"$query\". Verifique a ortografia ou tente menos palavras.';
  }

  @override
  String get searchFailed => 'Não foi possível buscar. Tente novamente.';

  @override
  String get searchMoreFailed => 'Não foi possível carregar mais resultados.';

  @override
  String get loadingMoreResults => 'Carregando mais resultados';

  @override
  String get reminderTitle => 'Acompanhamento pendente';

  @override
  String get reminderBody => 'Abra o My Little CRM para ver os detalhes.';

  @override
  String get reminderGone => 'Esse acompanhamento não existe mais.';

  @override
  String get remindersOff =>
      'Os lembretes estão desativados. Permita notificações para ser avisado dos acompanhamentos. Se você as desativou, ative-as novamente em Configurações.';

  @override
  String get notNow => 'Agora não';

  @override
  String get allowNotifications => 'Permitir notificações';

  @override
  String get backupUnavailable =>
      'Backup e restauração não estão disponíveis na demonstração.';

  @override
  String get backupNotice =>
      'O backup contém todo o seu registro. Ele NÃO é criptografado: qualquer pessoa que consiga abrir o arquivo pode ler seus dados. Guarde-o em um local confiável.';

  @override
  String get backupTitle => 'Fazer backup de tudo?';

  @override
  String get backupAction => 'Criar backup sem criptografia';

  @override
  String get creatingBackup => 'Criando backup…';

  @override
  String get saveBackup => 'Salvar backup';

  @override
  String get backupSaved => 'Backup salvo (sem criptografia)';

  @override
  String get backupFailed =>
      'Não foi possível criar o backup. Tente novamente.';

  @override
  String get chooseBackup => 'Escolha um backup do My Little CRM';

  @override
  String get restoreFailed => 'Não foi possível restaurar. Tente novamente.';

  @override
  String get restoreTitle => 'Restaurar este backup?';

  @override
  String restoreBody(String when, String parties, String interactions) {
    return 'Backup de $when: $parties e $interactions.\n\nEle substitui tudo neste registro. Antes, uma cópia do registro atual é guardada.';
  }

  @override
  String get restoreAction => 'Substituir e restaurar';

  @override
  String get restoring => 'Verificando e restaurando…';

  @override
  String restored(String parties, String interactions) {
    return 'Restaurado: $parties e $interactions';
  }

  @override
  String notRestored(String reason) {
    return 'Não restaurado: $reason';
  }

  @override
  String get restoreUnchanged =>
      'Não foi possível restaurar. Seu registro não foi alterado.';

  @override
  String get notABackup => 'Este arquivo não é um backup do My Little CRM.';

  @override
  String get backupDamaged =>
      'Este arquivo de backup está incompleto ou danificado.';

  @override
  String get backupNewer =>
      'Este backup foi criado por uma versão mais recente do My Little CRM.';

  @override
  String get exportNotice =>
      'O arquivo contém todos os contatos e interações em JSON legível. Ele NÃO é criptografado: qualquer pessoa que consiga abri-lo pode ler seus dados. Guarde-o em um local confiável.';

  @override
  String get exportTitle => 'Exportar tudo?';

  @override
  String get exportAction => 'Exportar arquivo sem criptografia';

  @override
  String get saveExport => 'Salvar exportação sem criptografia';

  @override
  String exported(String parties, String interactions) {
    return 'Exportado: $parties e $interactions (sem criptografia)';
  }

  @override
  String get exportFailed => 'Não foi possível exportar. Tente novamente.';

  @override
  String get exportPdfTitle => 'Exportar tudo em PDF?';

  @override
  String get exportPdfAction => 'Criar relatório PDF';

  @override
  String get creatingPdfReport => 'Criando relatório PDF…';

  @override
  String get createPdfFailed =>
      'Não foi possível criar o PDF. Tente novamente.';

  @override
  String get savePdfReport => 'Salvar relatório PDF';

  @override
  String get savedPdfReport =>
      'Relatório PDF salvo (sem criptografia, não importável)';

  @override
  String get savePdfFailed => 'Não foi possível salvar o PDF. Tente novamente.';

  @override
  String get chooseExport => 'Escolha um arquivo \"Exportar tudo\"';

  @override
  String get importFailed => 'Não foi possível importar. Tente novamente.';

  @override
  String get importTitle => 'Importar esta exportação?';

  @override
  String importBody(String parties, String interactions) {
    return 'Adicionar $parties e $interactions a este registro vazio?';
  }

  @override
  String get importAction => 'Importar';

  @override
  String imported(String parties, String interactions) {
    return 'Importado: $parties e $interactions';
  }

  @override
  String get ledgerNotEmpty =>
      'A importação só funciona em um registro vazio. Exclua primeiro os registros existentes.';

  @override
  String get invalidJson => 'Este arquivo não é um JSON válido.';

  @override
  String get notAnExport =>
      'Este arquivo não é um arquivo \"Exportar tudo\" do My Little CRM.';

  @override
  String get exportNewer =>
      'Esta exportação foi criada por uma versão mais recente do My Little CRM.';

  @override
  String get saveHistory => 'Salvar histórico de comunicações';

  @override
  String get pdfUnsupportedText =>
      'O PDF não consegue exibir corretamente todos os caracteres deste histórico. Escolha JSON.';

  @override
  String pdfAffected(String names) {
    return 'Contatos afetados: $names.';
  }

  @override
  String pdfAndMore(String names, int count) {
    return '$names e mais $count';
  }

  @override
  String pdfTooLong(String name, int pages) {
    return 'O histórico de \"$name\" precisa de mais de $pages páginas PDF, por isso nenhum arquivo foi salvo. Escolha JSON.';
  }

  @override
  String get pdfNotice =>
      'Este PDF é um relatório legível. Ele NÃO é criptografado: qualquer pessoa que consiga abrir o arquivo pode ler seus dados. Ele não pode ser importado; somente o arquivo JSON \"Exportar tudo\" pode.';

  @override
  String get pdfReportTitle => 'My Little CRM - relatório do registro';

  @override
  String pdfGenerated(String when) {
    return 'Gerado: $when';
  }

  @override
  String get pdfContents => 'Sumário';

  @override
  String get pdfNoInteractions => 'Nenhuma interação registrada.';

  @override
  String get pdfContact => 'Atendente';

  @override
  String get pdfPhone => 'Número de telefone';

  @override
  String get pdfEmail => 'Endereço de e-mail';

  @override
  String get pdfReferences => 'Referências';

  @override
  String get pdfCommitment => 'Compromisso';

  @override
  String get pdfRecord => 'Registro';

  @override
  String get pdfCreated => 'Criado';

  @override
  String get reminderChannel => 'Lembretes de acompanhamento';

  @override
  String get reminderChannelNote => 'Lembretes quando um acompanhamento vence';
}
