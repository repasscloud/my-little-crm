// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Korean (`ko`).
class AppLocalizationsKo extends AppLocalizations {
  AppLocalizationsKo([String locale = 'ko']) : super(locale);

  @override
  String get cancel => '취소';

  @override
  String get close => '닫기';

  @override
  String get done => '완료';

  @override
  String get undo => '실행 취소';

  @override
  String get undone => '실행을 취소했습니다';

  @override
  String get undoFailed => '실행을 취소하지 못했습니다. 다시 시도해 주세요.';

  @override
  String get retry => '다시 시도';

  @override
  String get tryAgain => '다시 시도';

  @override
  String get error => '오류';

  @override
  String get loading => '불러오는 중';

  @override
  String get openingRecords => '기록을 여는 중';

  @override
  String get startupFailed =>
      'My Little CRM에서 기록을 열지 못했습니다. 변경되거나 삭제된 내용은 없습니다. 다시 시도해 주세요.';

  @override
  String get demoBanner =>
      '데모 모드: My Little CRM의 임시 체험판입니다. 페이지를 새로 고치거나 닫으면 변경한 내용이 모두 사라집니다.';

  @override
  String get today => '오늘';

  @override
  String get yesterday => '어제';

  @override
  String get tomorrow => '내일';

  @override
  String get methodPhone => '전화';

  @override
  String get methodEmail => '이메일';

  @override
  String get methodSms => '문자 메시지';

  @override
  String get methodLetter => '우편';

  @override
  String get methodChat => '채팅';

  @override
  String get methodOther => '기타';

  @override
  String get statusOpen => '진행 중';

  @override
  String get statusCompleted => '완료됨';

  @override
  String get navInteractions => '연락 기록';

  @override
  String get navFollowUps => '후속 조치';

  @override
  String get navParties => '연락처';

  @override
  String get navSearch => '검색';

  @override
  String overdueCount(int count) {
    return '기한 지남 $count건';
  }

  @override
  String followUpsOverdue(int count) {
    return '후속 조치, 기한 지남 $count건';
  }

  @override
  String get addInteraction => '기록 추가';

  @override
  String addInteractionShortcut(String keys) {
    return '기록 추가($keys)';
  }

  @override
  String get moreOptions => '옵션 더보기';

  @override
  String get selectPartyHint => '연락처를 선택하면 기록이 표시됩니다';

  @override
  String get selectInteractionHint => '기록을 선택하면 해당 연락처의 전체 기록이 표시됩니다';

  @override
  String get keyboardShortcuts => '키보드 단축키';

  @override
  String shortcutRange(String first, String last) {
    return '$first ~ $last';
  }

  @override
  String get shortcutSections => '연락 기록, 후속 조치, 연락처, 검색';

  @override
  String get shortcutEscape => '편집 창 닫기, 검색어 또는 선택 지우기';

  @override
  String get menuExportJson => '전체 내보내기(JSON)';

  @override
  String get menuExportJsonNote => '암호화되지 않음';

  @override
  String get menuExportJsonLong => '전체 내보내기(JSON, 암호화되지 않음)';

  @override
  String get menuExportPdf => '전체 내보내기(PDF)';

  @override
  String get menuExportPdfNote => '읽기용 보고서 · 암호화 및 가져오기 불가';

  @override
  String get menuExportPdfLong => '전체 내보내기(PDF 보고서)';

  @override
  String get menuImport => '내보낸 파일 가져오기';

  @override
  String get menuImportNote => '기록이 비어 있을 때만 가능';

  @override
  String get menuImportLong => '내보낸 파일 가져오기(기록이 비어 있을 때만)';

  @override
  String get menuBackup => '백업…';

  @override
  String get menuBackupNote => '전체 기록 · 암호화되지 않음';

  @override
  String get menuBackupLong => '백업…(전체 기록, 암호화되지 않음)';

  @override
  String get menuRestore => '백업에서 복원…';

  @override
  String get menuRestoreNote => '현재 기록을 대체함';

  @override
  String get menuRestoreLong => '백업에서 복원…(현재 기록을 대체함)';

  @override
  String get settings => '설정';

  @override
  String get settingsLanguage => '언어';

  @override
  String get settingsLanguageSystem => '기기 설정과 동일';

  @override
  String get settingsAppearance => '화면 모드';

  @override
  String get settingsAppearanceSystem => '시스템';

  @override
  String get settingsAppearanceLight => '라이트';

  @override
  String get settingsAppearanceDark => '다크';

  @override
  String get settingsReminderDetails => '알림에 세부 정보 표시';

  @override
  String get settingsReminderDetailsNote => '연락처 이름과 요약';

  @override
  String get settingsReminderHelp =>
      '알림은 잠금 화면에 표시될 수 있습니다. 이 설정을 끄면 \"후속 조치 기한\"이라고만 표시됩니다. 이미 표시된 알림의 내용은 바뀌지 않습니다.';

  @override
  String get settingsSaveFailed => '설정을 저장하지 못했습니다. 앱을 닫을 때까지만 적용됩니다.';

  @override
  String settingsVersion(String version) {
    return '버전 $version';
  }

  @override
  String get settingsAbout => '정보';

  @override
  String get settingsLegal => '법적 고지';

  @override
  String get openSourceLicences => '오픈 소스 라이선스';

  @override
  String get searchLicences => '라이선스 검색';

  @override
  String get clearSearch => '검색어 지우기';

  @override
  String get loadingLicences => '라이선스를 불러오는 중';

  @override
  String get loadLicencesFailed => '라이선스를 불러올 수 없습니다. 다시 시도해 주세요.';

  @override
  String licenceCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '고지 $count개',
    );
    return '$_temp0';
  }

  @override
  String get contactSupport => '지원팀에 문의';

  @override
  String contactSupportFailed(String email) {
    return '이메일 앱을 열 수 없습니다. $email(으)로 보내 주세요.';
  }

  @override
  String get newInteraction => '새 기록';

  @override
  String get editInteraction => '기록 편집';

  @override
  String get partyField => '회사 또는 사람';

  @override
  String get partyFieldHelp => '변경하면 이 기록이 다른 연락처로 이동합니다';

  @override
  String get partyRequired => '회사 또는 사람을 입력하세요';

  @override
  String get summaryField => '어떤 이야기를 나누었나요?';

  @override
  String get summaryRequired => '대화 내용을 입력하세요';

  @override
  String get methodField => '연락 방법';

  @override
  String get contactField => '담당자 이름(선택 사항)';

  @override
  String get phoneField => '전화번호(선택 사항)';

  @override
  String get emailField => '이메일 주소(선택 사항)';

  @override
  String get referencesField => '참조 번호(쉼표로 구분)';

  @override
  String get commitmentField => '합의 또는 약속(선택 사항)';

  @override
  String occurredAt(String when) {
    return '연락 일시: $when';
  }

  @override
  String get futureDateHint => '미래 날짜입니다. 그대로 저장할 수 있습니다.';

  @override
  String get addFollowUpDate => '후속 조치 날짜 추가';

  @override
  String followUpAt(String when) {
    return '후속 조치: $when';
  }

  @override
  String get changeDueTime => '기한 시간 변경';

  @override
  String get addDueTime => '기한 시간 추가(선택 사항)';

  @override
  String get removeTime => '시간 삭제';

  @override
  String get removeFollowUp => '후속 조치 삭제';

  @override
  String get followUpBeforeHint => '후속 조치 날짜가 연락 날짜보다 빠릅니다.';

  @override
  String get noTimeHint => '시간을 지정하지 않으면 그날까지가 기한입니다.';

  @override
  String get completedHint => '완료된 후속 조치입니다. 다시 열려면 날짜를 선택하세요.';

  @override
  String get saveInteraction => '기록 저장';

  @override
  String get deleteInteraction => '기록 삭제';

  @override
  String get save => '저장';

  @override
  String get followUp => '후속 조치';

  @override
  String get discardTitle => '변경 내용을 취소할까요?';

  @override
  String get discardBody => '이 기록의 변경 내용이 저장되지 않았습니다.';

  @override
  String get keepEditing => '계속 편집';

  @override
  String get discard => '저장 안 함';

  @override
  String get saveFailed => '저장하지 못했습니다. 다시 시도해 주세요.';

  @override
  String get interactionGone => '이 기록이 삭제되어 변경 내용을 저장하지 못했습니다.';

  @override
  String get deleteInteractionTitle => '이 기록을 삭제할까요?';

  @override
  String get deleteInteractionBody => '연락처의 기록과 검색 결과에서 삭제됩니다.';

  @override
  String get delete => '삭제';

  @override
  String get interactionDeleted => '기록을 삭제했습니다';

  @override
  String get restoreInteractionFailed => '기록을 복원하지 못했습니다.';

  @override
  String get deleteFailed => '삭제하지 못했습니다. 다시 시도해 주세요.';

  @override
  String get attachments => '첨부 파일';

  @override
  String get attachFile => '파일 첨부';

  @override
  String attachmentTooLarge(String name) {
    return '25MB가 넘어 첨부하지 못한 파일: $name';
  }

  @override
  String get attachFailed => '파일을 첨부하지 못했습니다. 다시 시도해 주세요.';

  @override
  String attachmentOpen(String name) {
    return '$name 열기';
  }

  @override
  String attachmentOpenFailed(String name) {
    return '파일을 열지 못했습니다: $name. 사본을 저장해 보세요.';
  }

  @override
  String attachmentSaveCopy(String name) {
    return '$name 사본 저장';
  }

  @override
  String attachmentSaved(String name) {
    return '사본을 저장했습니다: $name';
  }

  @override
  String get attachmentSaveFailed => '파일을 저장하지 못했습니다. 다시 시도해 주세요.';

  @override
  String attachmentRemove(String name) {
    return '$name 삭제';
  }

  @override
  String attachmentCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '첨부 파일 $count개',
    );
    return '$_temp0';
  }

  @override
  String get attachmentMissing => '첨부 파일을 더 이상 사용할 수 없습니다.';

  @override
  String get exportNoAttachments =>
      '첨부 파일은 포함되지 않습니다. 첨부 파일을 보관하려면 \"백업…\"을 사용하세요.';

  @override
  String interactionCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '기록 $count건',
    );
    return '$_temp0';
  }

  @override
  String partyCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '연락처 $count개',
    );
    return '$_temp0';
  }

  @override
  String get loadingInteractions => '연락 기록을 불러오는 중';

  @override
  String get loadInteractionsFailed => '연락 기록을 불러오지 못했습니다. 다시 시도해 주세요.';

  @override
  String get noInteractionsYet => '아직 연락 기록이 없습니다';

  @override
  String get noInteractionsYetBody =>
      '전화, 이메일, 방문 내용과 그때 정한 약속이나 후속 조치를 기록해 보세요.';

  @override
  String get loadMoreFailed => '더 불러오지 못했습니다';

  @override
  String get loadingMoreInteractions => '연락 기록을 더 불러오는 중';

  @override
  String followUpCompletedDue(String when) {
    return '후속 조치 완료(기한: $when)';
  }

  @override
  String followUpOverdueDue(String when) {
    return '후속 조치 기한 지남(기한: $when)';
  }

  @override
  String followUpDue(String when) {
    return '후속 조치 기한: $when';
  }

  @override
  String get overdue => '기한 지남';

  @override
  String get dueToday => '오늘까지';

  @override
  String get upcoming => '예정';

  @override
  String sectionCount(String section, int count) {
    return '$section($count)';
  }

  @override
  String overdueWasDue(String when) {
    return '기한 지남 · 기한: $when';
  }

  @override
  String dueAt(String when) {
    return '기한: $when';
  }

  @override
  String completedWasDue(String when) {
    return '완료됨 · 기한: $when';
  }

  @override
  String get completeFollowUp => '후속 조치 완료';

  @override
  String get reopenFollowUp => '후속 조치 다시 열기';

  @override
  String get completeFailed => '후속 조치를 완료하지 못했습니다. 다시 시도해 주세요.';

  @override
  String get reopenFailed => '후속 조치를 다시 열지 못했습니다. 다시 시도해 주세요.';

  @override
  String completedSummary(String summary) {
    return '완료: $summary';
  }

  @override
  String get followUpConflict => '그사이 이 후속 조치가 변경되거나 삭제되었습니다. 변경된 내용은 없습니다.';

  @override
  String get loadFollowUpsFailed => '후속 조치를 불러오지 못했습니다. 다시 시도해 주세요.';

  @override
  String get loadingFollowUps => '후속 조치를 불러오는 중';

  @override
  String get noFollowUps => '남은 후속 조치가 없습니다';

  @override
  String get noFollowUpsBody => '모두 처리했습니다. 기록에 추가한 후속 조치가 기한별로 여기에 표시됩니다.';

  @override
  String get unknownParty => '알 수 없는 연락처';

  @override
  String recentlyCompleted(int count) {
    return '최근 완료($count)';
  }

  @override
  String get filterParties => '연락처 필터';

  @override
  String get clearFilter => '필터 지우기';

  @override
  String get loadPartiesFailed => '연락처를 불러오지 못했습니다. 다시 시도해 주세요.';

  @override
  String get loadingParties => '연락처를 불러오는 중';

  @override
  String get noPartiesYet => '아직 연락처가 없습니다';

  @override
  String get noPartiesYetBody =>
      '연락처는 연락을 주고받는 회사나 사람입니다. 연락 기록을 추가하면 여기에 표시됩니다.';

  @override
  String noPartiesMatch(String filter) {
    return '\"$filter\"에 해당하는 연락처가 없습니다.';
  }

  @override
  String lastContact(String when) {
    return '최근 연락: $when';
  }

  @override
  String get noInteractions => '연락 기록 없음';

  @override
  String deleteNamed(String name) {
    return '$name 삭제';
  }

  @override
  String deletePartyTitle(String name) {
    return '\"$name\" 연락처를 삭제할까요?';
  }

  @override
  String get deleteEmptyPartyBody => '이 연락처에는 기록이 없습니다. 삭제하면 되돌릴 수 없습니다.';

  @override
  String get deleteParty => '연락처 삭제';

  @override
  String partyKept(String name) {
    return '새 기록이 있어 삭제하지 않았습니다: $name';
  }

  @override
  String deletedNamed(String name) {
    return '삭제했습니다: $name';
  }

  @override
  String get deletePartyEmptyUndo =>
      '이 연락처에는 기록이 없습니다. 삭제 후 몇 초 동안 실행을 취소할 수 있습니다.';

  @override
  String deletePartyUndo(String interactions) {
    return '함께 삭제되는 항목: $interactions. 삭제 후 몇 초 동안 실행을 취소할 수 있습니다.';
  }

  @override
  String deletePartyAnd(String count) {
    return '연락처와 기록 $count건 삭제';
  }

  @override
  String get rename => '이름 변경';

  @override
  String get renameParty => '연락처 이름 변경';

  @override
  String renamedTo(String name) {
    return '이름을 변경했습니다: $name';
  }

  @override
  String get renameFailed => '이름을 변경하지 못했습니다. 다시 시도해 주세요.';

  @override
  String partyExistsTitle(String name) {
    return '\"$name\" 연락처가 이미 있습니다';
  }

  @override
  String partyExistsBody(String source, String target) {
    return '대신 \"$source\" 연락처를 \"$target\" 연락처에 병합할까요? 모든 기록이 그곳으로 이동합니다.';
  }

  @override
  String get merge => '병합';

  @override
  String get mergeInto => '다른 연락처에 병합';

  @override
  String get noMergeTarget => '병합할 다른 연락처가 없습니다.';

  @override
  String get mergeFailed => '병합하지 못했습니다. 다시 시도해 주세요.';

  @override
  String mergeTitle(String target) {
    return '\"$target\" 연락처에 병합할까요?';
  }

  @override
  String mergeBody(String interactions, String source, String target) {
    return '\"$source\"에서 \"$target\"(으)로 이동하는 항목: $interactions. \"$source\" 연락처는 삭제됩니다.';
  }

  @override
  String mergedInto(String name) {
    return '병합했습니다: $name';
  }

  @override
  String mergePickTitle(String name) {
    return '\"$name\" 병합 대상 선택…';
  }

  @override
  String get findParty => '연락처 찾기';

  @override
  String get partyActions => '연락처 작업';

  @override
  String get exportHistory => '기록 내보내기';

  @override
  String exportFormat(String format) {
    return '$format 내보내기';
  }

  @override
  String get creatingPdf => 'PDF 만드는 중…';

  @override
  String get historyExported => '기록을 내보냈습니다';

  @override
  String get exportHistoryFailed => '기록을 내보내지 못했습니다. 다시 시도해 주세요.';

  @override
  String get loadHistoryFailed => '기록을 불러오지 못했습니다. 다시 시도해 주세요.';

  @override
  String get loadingHistory => '기록을 불러오는 중';

  @override
  String get emptyHistory => '이 연락처의 기록이 없습니다';

  @override
  String get emptyHistoryBody => '이 연락처에 추가하거나 이곳으로 옮긴 기록이 여기에 표시됩니다.';

  @override
  String get edit => '편집';

  @override
  String undoNameClash(String name) {
    return '실행을 취소할 수 없습니다. \"$name\" 연락처가 이미 있습니다.';
  }

  @override
  String get undoChanged => '실행을 취소할 수 없습니다. 그사이 일부 기록이 변경되었습니다.';

  @override
  String get searchField => '대화 검색';

  @override
  String get searching => '검색 중';

  @override
  String get searchTitle => '기록 검색';

  @override
  String get searchBody => '연락처, 담당자, 요약 또는 참조 번호로 검색하세요.';

  @override
  String get searchCleared => '검색어를 지웠습니다. 다시 검색하려면 입력하세요.';

  @override
  String get noMatches => '검색 결과 없음';

  @override
  String noMatchesBody(String query) {
    return '\"$query\"에 대한 검색 결과가 없습니다. 철자를 확인하거나 검색어를 줄여 보세요.';
  }

  @override
  String get searchFailed => '검색하지 못했습니다. 다시 시도해 주세요.';

  @override
  String get searchMoreFailed => '결과를 더 불러오지 못했습니다.';

  @override
  String get loadingMoreResults => '결과를 더 불러오는 중';

  @override
  String get reminderTitle => '후속 조치 기한';

  @override
  String get reminderBody => '자세한 내용은 My Little CRM에서 확인하세요.';

  @override
  String get reminderGone => '해당 후속 조치가 더 이상 없습니다.';

  @override
  String get remindersOff =>
      '알림이 꺼져 있습니다. 후속 조치 기한에 알림을 받으려면 알림을 허용하세요. 직접 끈 경우에는 설정에서 다시 켜세요.';

  @override
  String get notNow => '나중에';

  @override
  String get allowNotifications => '알림 허용';

  @override
  String get backupUnavailable => '데모에서는 백업과 복원을 사용할 수 없습니다.';

  @override
  String get backupNotice =>
      '백업에는 전체 기록이 담깁니다. 암호화되지 않으므로 파일을 열 수 있는 사람은 누구나 기록을 읽을 수 있습니다. 신뢰할 수 있는 곳에 보관하세요.';

  @override
  String get backupTitle => '전체 기록을 백업할까요?';

  @override
  String get backupAction => '암호화되지 않은 백업 만들기';

  @override
  String get creatingBackup => '백업 만드는 중…';

  @override
  String get saveBackup => '백업 저장';

  @override
  String get backupSaved => '백업을 저장했습니다(암호화되지 않음)';

  @override
  String get backupFailed => '백업을 만들지 못했습니다. 다시 시도해 주세요.';

  @override
  String get chooseBackup => 'My Little CRM 백업 선택';

  @override
  String get restoreFailed => '복원하지 못했습니다. 다시 시도해 주세요.';

  @override
  String get restoreTitle => '이 백업을 복원할까요?';

  @override
  String restoreBody(String when, String parties, String interactions) {
    return '$when 백업: $parties, $interactions.\n\n현재 기록 전체를 대체합니다. 먼저 현재 기록의 사본을 같은 위치에 보관합니다.';
  }

  @override
  String get restoreAction => '대체하고 복원';

  @override
  String get restoring => '확인 및 복원 중…';

  @override
  String restored(String parties, String interactions) {
    return '복원했습니다: $parties, $interactions';
  }

  @override
  String notRestored(String reason) {
    return '복원하지 못했습니다: $reason';
  }

  @override
  String get restoreUnchanged => '복원하지 못했습니다. 기록은 변경되지 않았습니다.';

  @override
  String get notABackup => 'My Little CRM 백업 파일이 아닙니다.';

  @override
  String get backupDamaged => '백업 파일이 불완전하거나 손상되었습니다.';

  @override
  String get backupNewer => '더 새로운 버전의 My Little CRM에서 만든 백업입니다.';

  @override
  String get exportNotice =>
      '파일에는 모든 연락처와 기록이 누구나 읽을 수 있는 JSON으로 담깁니다. 암호화되지 않으므로 파일을 열 수 있는 사람은 누구나 기록을 읽을 수 있습니다. 신뢰할 수 있는 곳에 보관하세요.';

  @override
  String get exportTitle => '전체 기록을 내보낼까요?';

  @override
  String get exportAction => '암호화되지 않은 파일로 내보내기';

  @override
  String get saveExport => '암호화되지 않은 파일 저장';

  @override
  String exported(String parties, String interactions) {
    return '내보냈습니다: $parties, $interactions(암호화되지 않음)';
  }

  @override
  String get exportFailed => '내보내지 못했습니다. 다시 시도해 주세요.';

  @override
  String get exportPdfTitle => '전체 기록을 PDF로 내보낼까요?';

  @override
  String get exportPdfAction => 'PDF 보고서 만들기';

  @override
  String get creatingPdfReport => 'PDF 보고서 만드는 중…';

  @override
  String get createPdfFailed => 'PDF를 만들지 못했습니다. 다시 시도해 주세요.';

  @override
  String get savePdfReport => 'PDF 보고서 저장';

  @override
  String get savedPdfReport => 'PDF 보고서를 저장했습니다(암호화 및 가져오기 불가)';

  @override
  String get savePdfFailed => 'PDF를 저장하지 못했습니다. 다시 시도해 주세요.';

  @override
  String get chooseExport => '\"전체 내보내기\" 파일 선택';

  @override
  String get importFailed => '가져오지 못했습니다. 다시 시도해 주세요.';

  @override
  String get importTitle => '이 파일을 가져올까요?';

  @override
  String importBody(String parties, String interactions) {
    return '비어 있는 기록에 다음 항목을 추가할까요? $parties, $interactions';
  }

  @override
  String get importAction => '가져오기';

  @override
  String imported(String parties, String interactions) {
    return '가져왔습니다: $parties, $interactions';
  }

  @override
  String get ledgerNotEmpty => '기록이 비어 있을 때만 가져올 수 있습니다. 먼저 기존 기록을 삭제하세요.';

  @override
  String get invalidJson => '올바른 JSON 파일이 아닙니다.';

  @override
  String get notAnExport => 'My Little CRM의 \"전체 내보내기\" 파일이 아닙니다.';

  @override
  String get exportNewer => '더 새로운 버전의 My Little CRM에서 내보낸 파일입니다.';

  @override
  String get saveHistory => '연락 기록 저장';

  @override
  String get pdfUnsupportedText =>
      '이 기록에는 PDF로 표시할 수 없는 문자가 있습니다. 대신 JSON을 선택하세요.';

  @override
  String pdfAffected(String names) {
    return '해당 연락처: $names.';
  }

  @override
  String pdfAndMore(String names, int count) {
    return '$names 외 $count개';
  }

  @override
  String pdfTooLong(String name, int pages) {
    return '\"$name\" 기록이 PDF $pages페이지를 넘어 파일을 저장하지 않았습니다. 대신 JSON을 선택하세요.';
  }

  @override
  String get pdfNotice =>
      '이 PDF는 읽기용 보고서입니다. 암호화되지 않으므로 파일을 열 수 있는 사람은 누구나 기록을 읽을 수 있습니다. 이 파일은 가져올 수 없으며, JSON \"전체 내보내기\" 파일만 가져올 수 있습니다.';

  @override
  String get pdfReportTitle => 'My Little CRM - 전체 기록 보고서';

  @override
  String pdfGenerated(String when) {
    return '작성 일시: $when';
  }

  @override
  String get pdfContents => '목차';

  @override
  String get pdfNoInteractions => '연락 기록이 없습니다.';

  @override
  String get pdfContact => '담당자';

  @override
  String get pdfPhone => '전화번호';

  @override
  String get pdfEmail => '이메일 주소';

  @override
  String get pdfReferences => '참조 번호';

  @override
  String get pdfCommitment => '약속';

  @override
  String get pdfRecord => '기록 ID';

  @override
  String get pdfCreated => '생성 일시';

  @override
  String get reminderChannel => '후속 조치 알림';

  @override
  String get reminderChannelNote => '후속 조치 기한이 되면 알림';
}
