import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// One package (or font, or library) and every notice that applies to it.
class PackageLicences {
  const PackageLicences(this.name, this.notices);
  final String name;
  final List<String> notices;
}

/// The bundled list of notices Flutter doesn't collect by itself: fonts,
/// icons and Android libraries. tool/licences/check.dart reads it too.
const noticesAsset = 'assets/licences/notices.json';

/// The entry's original text. Only entries without one (none today) are put
/// together from Flutter's reformatted paragraphs.
String _text(LicenseEntry entry) => entry is LicenseEntryWithLineBreaks
    ? entry.text
    : entry.paragraphs.map((p) => p.text).join('\n\n');

/// Every notice in [source] (the app's licence registry), grouped by package
/// in alphabetical order. A notice shared by packages is listed under each.
Future<List<PackageLicences>> loadLicences([
  Stream<LicenseEntry>? source,
]) async {
  final byPackage = <String, List<String>>{};
  await for (final entry in source ?? LicenseRegistry.licenses) {
    final text = _text(entry);
    for (final package in entry.packages) {
      (byPackage[package] ??= []).add(text);
    }
  }
  return [
    for (final MapEntry(key: name, value: notices) in byPackage.entries)
      PackageLicences(name, notices),
  ]..sort((a, b) {
    final order = a.name.toLowerCase().compareTo(b.name.toLowerCase());
    return order != 0 ? order : a.name.compareTo(b.name);
  });
}

/// The packages whose name contains [query], ignoring case.
List<PackageLicences> filterLicences(List<PackageLicences> all, String query) {
  final wanted = query.trim().toLowerCase();
  return [
    for (final package in all)
      if (package.name.toLowerCase().contains(wanted)) package,
  ];
}

/// Adds the notices in [noticesAsset] to the licence registry. They are read
/// from the app's own files, and only when the licences are opened.
void registerThirdPartyNotices() => LicenseRegistry.addLicense(
  () => thirdPartyNotices(
    rootBundle,
    platform: defaultTargetPlatform,
    web: kIsWeb,
  ),
);

/// The notices for what ships on [platform] (or in the [web] demo).
@visibleForTesting
Stream<LicenseEntry> thirdPartyNotices(
  AssetBundle bundle, {
  required TargetPlatform platform,
  required bool web,
}) async* {
  final entries = jsonDecode(await bundle.loadString(noticesAsset)) as List;
  for (final entry in entries.cast<Map<String, Object?>>()) {
    final platforms = entry['platforms'] as List?;
    if (platforms != null && (web || !platforms.contains(platform.name))) {
      continue;
    }
    final attribution = entry['attribution'] as String?;
    final text = await bundle.loadString(entry['file']! as String);
    yield LicenseEntryWithLineBreaks(
      (entry['packages']! as List).cast<String>(),
      attribution == null ? text : '$attribution\n\n$text',
    );
  }
}
