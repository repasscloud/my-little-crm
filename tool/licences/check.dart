// Flags dependencies, Android libraries and bundled assets whose licence
// nobody has reviewed, or whose notice is missing (#127). Run by GitHub
// Actions. See docs/LICENCES.md.
//
//   dart run tool/licences/check.dart [--gradle <file>] [--update]
//
// --gradle  the output of Gradle's `dependencies` task, to check Android too
// --update  accept what is there now as the new baseline
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';

const _baselineFile = 'tool/licences/baseline.json';
const _noticesFile = 'assets/licences/notices.json';

/// Written for a licence the script can't name. The check fails until a
/// person replaces it.
const unknownLicence = 'REVIEW';

class Licence {
  const Licence(this.kind, this.sha256);
  final String kind;

  /// Of every licence and notice file in the package, so any change shows.
  final String sha256;
}

class Found {
  const Found({
    required this.packages,
    required this.android,
    required this.assets,
  });
  final Map<String, Licence> packages;

  /// Library to licence; null when Gradle's list wasn't given.
  final Map<String, String>? android;
  final List<String> assets;
}

String licenceKind(String text) {
  final flat = text.replaceAll(RegExp(r'\s+'), ' ');
  if (text.contains('\n${'-' * 80}\n')) return 'Multiple';
  for (final (marker, kind) in [
    ('Mozilla Public License', 'MPL-2.0'),
    ('GNU LESSER GENERAL', 'LGPL'),
    ('GNU GENERAL PUBLIC', 'GPL'),
    ('GNU AFFERO', 'AGPL'),
    ('Apache License', 'Apache-2.0'),
    ('Permission is hereby granted, free of charge', 'MIT'),
    ('Redistribution and use in source and binary', 'BSD'),
  ]) {
    if (flat.toLowerCase().contains(marker.toLowerCase())) return kind;
  }
  return unknownLicence;
}

/// Library to resolved version, from Gradle's `dependencies` task. Flutter's
/// own engine is left out: its notices come with the Flutter SDK.
Map<String, String> gradleLibraries(String output) => {
  for (final m in RegExp(
    r'--- ([\w.-]+:[\w.-]+):(\{[^}]*\}|[^\s:]+)(?: -> (\S+))?',
  ).allMatches(output))
    if (!m[1]!.startsWith('io.flutter:')) m[1]!: m[3] ?? m[2]!,
};

List<String> licenceProblems(
  Found found, {
  required Map<String, Object?> baseline,
  required List<Map<String, Object?>> notices,
  required bool Function(String path) exists,
}) {
  final problems = <String>[];
  final known = (baseline['packages']! as Map).cast<String, Map>();
  for (final MapEntry(key: name, value: licence) in found.packages.entries) {
    final entry = known[name];
    if (entry == null) {
      problems.add('$name: new package, licence ${licence.kind}');
    } else if (entry['licence'] == unknownLicence) {
      problems.add('$name: unknown licence, name it in $_baselineFile');
    } else if (entry['sha256'] != licence.sha256) {
      problems.add('$name: licence text changed, now ${licence.kind}');
    }
  }
  final covers = [
    for (final n in notices) ...((n['covers'] as List?) ?? const []),
  ].cast<String>();
  final reviewed = (baseline['android']! as Map).cast<String, String>();
  for (final MapEntry(key: name, value: kind)
      in (found.android ?? const <String, String>{}).entries) {
    if (reviewed[name] == null) {
      problems.add('$name: new Android library, licence $kind');
    } else if (reviewed[name] == unknownLicence) {
      problems.add('$name: unknown licence, name it in $_baselineFile');
    } else if (kind != unknownLicence && kind != reviewed[name]) {
      problems.add('$name: licence was ${reviewed[name]}, now $kind');
    } else if (!covers.any(name.startsWith)) {
      problems.add('$name: no notice covers it in $_noticesFile');
    }
  }
  final noticeNames = {for (final n in notices) ...n['packages']! as List};
  final owners = (baseline['assets']! as Map).cast<String, String>();
  for (final asset in found.assets) {
    final owner = owners[asset];
    if (owner == null || owner == unknownLicence) {
      problems.add('$asset: new asset, say whose it is in $_baselineFile');
    } else if (owner != 'own' && !noticeNames.contains(owner)) {
      problems.add('$asset: no notice named $owner in $_noticesFile');
    }
  }
  for (final n in notices) {
    if (!exists(n['file']! as String)) {
      problems.add('${n['file']}: missing, but listed in $_noticesFile');
    }
  }
  return problems;
}

/// Every package whose licence Flutter puts in the app: all of them, as it
/// doesn't leave development packages out.
Map<String, Licence> _packages() {
  final config = File('.dart_tool/package_config.json').absolute;
  if (!config.existsSync()) throw 'Run `flutter pub get` first.';
  final json = jsonDecode(config.readAsStringSync()) as Map;
  final flutterRoot = '${json['flutterRoot']}/';
  final result = <String, Licence>{};
  for (final package in (json['packages'] as List).cast<Map>()) {
    final root = config.uri.resolve('${package['rootUri']}/');
    if (package['rootUri'] == '../') continue; // This app.
    final files = [
      for (final f in Directory.fromUri(root).listSync().whereType<File>())
        if (RegExp(
          r'^(licen[sc]e|notice|copying)',
          caseSensitive: false,
        ).hasMatch(f.uri.pathSegments.last))
          f,
    ]..sort((a, b) => a.path.compareTo(b.path));
    if (files.isEmpty && '$root'.startsWith(flutterRoot)) {
      continue; // Part of Flutter, under its licence (package `flutter`).
    }
    final text = files.map((f) => f.readAsStringSync()).join('\n');
    result[package['name'] as String] = Licence(
      files.isEmpty ? unknownLicence : licenceKind(text),
      '${sha256.convert(utf8.encode(text))}',
    );
  }
  return result;
}

/// The licence in the library's POM, from Gradle's cache.
String _pomLicence(String library, String version) {
  final gradle =
      Platform.environment['GRADLE_USER_HOME'] ??
      '${Platform.environment['HOME']}/.gradle';
  final folder = Directory(
    '$gradle/caches/modules-2/files-2.1/'
    '${library.replaceFirst(':', '/')}/$version',
  );
  if (!folder.existsSync()) return unknownLicence;
  for (final file in folder.listSync(recursive: true).whereType<File>()) {
    if (!file.path.endsWith('.pom')) continue;
    final names = RegExp(r'<license>\s*<name>([^<]*)</name>')
        .allMatches(file.readAsStringSync())
        .map((m) => m[1]!.trim())
        .toSet();
    if (names.isEmpty) return unknownLicence;
    return names
        .map((n) => n.contains('Apache') ? 'Apache-2.0' : n)
        .join(' AND ');
  }
  return unknownLicence;
}

void main(List<String> args) {
  final gradleAt = args.indexOf('--gradle');
  final found = Found(
    packages: _packages(),
    android: gradleAt < 0
        ? null
        : gradleLibraries(File(args[gradleAt + 1]).readAsStringSync())
              .map((library, v) => MapEntry(library, _pomLicence(library, v))),
    assets: [
      for (final f in Directory('assets').listSync(recursive: true))
        if (f is File &&
            !RegExp(r'(\.(txt|json)|\.DS_Store)$').hasMatch(f.path))
          f.path.replaceAll(r'\', '/'),
    ]..sort(),
  );
  if (found.android?.isEmpty ?? false) {
    stderr.writeln('No Android libraries in ${args[gradleAt + 1]}.');
    exit(2);
  }
  final file = File(_baselineFile);
  var baseline = file.existsSync()
      ? jsonDecode(file.readAsStringSync()) as Map<String, Object?>
      : <String, Object?>{'packages': {}, 'android': {}, 'assets': {}};

  if (args.contains('--update')) {
    // A licence named by a person is kept while the script can't name it.
    String keep(String kind, Object? old) =>
        kind == unknownLicence && old is String ? old : kind;
    final packages = baseline['packages']! as Map;
    final android = baseline['android']! as Map;
    final assets = baseline['assets']! as Map;
    Map<String, Object?> sorted(Map<String, Object?> map) => {
      for (final key in map.keys.toList()..sort()) key: map[key],
    };
    baseline = {
      'packages': sorted({
        for (final MapEntry(key: name, value: l) in found.packages.entries)
          name: {
            'licence': packages[name]?['sha256'] == l.sha256
                ? packages[name]['licence']
                : l.kind,
            'sha256': l.sha256,
          },
      }),
      'android': found.android == null
          ? android
          : sorted({
              for (final MapEntry(key: name, value: kind)
                  in found.android!.entries)
                name: keep(kind, android[name]),
            }),
      'assets': {
        for (final asset in found.assets)
          asset: assets[asset] ?? unknownLicence,
      },
    };
    file.writeAsStringSync(
      '${const JsonEncoder.withIndent('  ').convert(baseline)}\n',
    );
  }

  final problems = licenceProblems(
    found,
    baseline: baseline,
    notices: (jsonDecode(File(_noticesFile).readAsStringSync()) as List).cast(),
    exists: (path) => File(path).existsSync(),
  );
  if (problems.isNotEmpty) {
    final prefix = Platform.environment['GITHUB_ACTIONS'] == 'true'
        ? '::error::'
        : '';
    for (final p in problems) {
      stdout.writeln('$prefix$p');
    }
    stdout.writeln('Review these, then follow docs/LICENCES.md.');
    exit(1);
  }
  stdout.writeln(
    'Licences reviewed: ${found.packages.length} packages, '
    '${found.android?.length ?? 'no'} Android libraries, '
    '${found.assets.length} assets.',
  );
}
