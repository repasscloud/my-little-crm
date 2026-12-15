/// Suggested names for exported files (#86).
///
/// Every name ends with the LOCAL calendar day of the export, so an export
/// made at 9 am in Sydney is not dated the previous (UTC) day.
library;

/// `YYYY-MM-DD` for the local calendar day of [moment].
String exportFileDate(DateTime moment) {
  final local = moment.toLocal();
  String two(int value) => value.toString().padLeft(2, '0');
  return '${local.year.toString().padLeft(4, '0')}-'
      '${two(local.month)}-${two(local.day)}';
}

/// Longest slug, in Unicode code points. Even at four UTF-8 bytes each, the
/// slug plus `-history-YYYY-MM-DD.json` stays under the 255-byte limit of
/// common file systems (and the 255 UTF-16 units of NTFS).
const maxFileSlugLength = 48;

/// Used when a party name has no letters or digits at all (e.g. only emoji).
const fallbackFileSlug = 'party';

/// [name] as a file-name part that is safe on Windows, macOS, Linux, Android
/// and iOS.
///
/// Letters (in any script), combining marks and digits are kept and
/// lower-cased; every other run of characters (spaces, punctuation, emoji,
/// control characters and the reserved `< > : " / \ | ? *`) becomes one `-`.
/// No leading or trailing `-` or `.` is left, the length is capped at
/// [maxFileSlugLength] code points, and an empty result becomes
/// [fallbackFileSlug]. Windows device names (`CON`, `NUL`, ...) are only
/// reserved as a whole base name, and the slug is always followed by more
/// text, so they need no special case.
String fileSlug(String name) {
  var slug = name
      .toLowerCase()
      .replaceAll(_notWordCharacters, '-')
      .replaceAll(_edgeDashes, '');
  final runes = slug.runes;
  if (runes.length > maxFileSlugLength) {
    slug = String.fromCharCodes(runes.take(maxFileSlugLength))
        .replaceAll(_edgeDashes, '');
  }
  return slug.isEmpty ? fallbackFileSlug : slug;
}

final _notWordCharacters = RegExp(r'[^\p{L}\p{M}\p{N}]+', unicode: true);
final _edgeDashes = RegExp(r'^-+|-+$');

/// `<party-slug>-history-YYYY-MM-DD.<extension>` for one party's export.
String partyHistoryFileName(
  String partyName,
  DateTime moment,
  String extension,
) => '${fileSlug(partyName)}-history-${exportFileDate(moment)}.$extension';
