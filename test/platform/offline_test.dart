// The app is offline-first (#7): nothing in lib/ talks to the network, and
// no networking package is a direct dependency. Local notifications and file
// pickers are not network APIs and are allowed.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

final _networkApis = <String, RegExp>{
  'dart:io HttpClient': RegExp(r'\bHttpClient\b'),
  'sockets': RegExp(r'\b(Raw)?(Secure)?(Server)?Socket\b'),
  'WebSocket': RegExp(r'\bWebSocket\b'),
  'browser requests': RegExp(r'\b(HttpRequest|XMLHttpRequest)\b'),
  'networking packages': RegExp(
    r'''package:(http|dio|web_socket_channel|url_launcher|grpc|socket_io_client|firebase_\w+|cloud_firestore)/''',
  ),
  'remote URLs': RegExp(r'''Uri\.(parse|https?)\(\s*['"]https?:'''),
};

void main() {
  test('lib/ uses no network APIs', () {
    final offenders = <String>[];
    final files = Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'));
    expect(files, isNotEmpty);
    for (final file in files) {
      final lines = file.readAsLinesSync();
      for (final (index, line) in lines.indexed) {
        if (line.trimLeft().startsWith('//')) continue;
        for (final MapEntry(key: name, value: pattern)
            in _networkApis.entries) {
          if (pattern.hasMatch(line)) {
            offenders.add('${file.path}:${index + 1} ($name): ${line.trim()}');
          }
        }
      }
    }
    expect(offenders, isEmpty, reason: offenders.join('\n'));
  });

  test('no networking package is a direct dependency', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    final dependencies = RegExp(
      r'^dependencies:\n((?:[ #].*\n|\n)*)',
      multiLine: true,
    ).firstMatch(pubspec)!.group(1)!;
    for (final package in [
      'http',
      'dio',
      'web_socket_channel',
      'url_launcher',
      'grpc',
      'firebase_core',
    ]) {
      expect(
        RegExp('^  $package:', multiLine: true).hasMatch(dependencies),
        isFalse,
        reason: package,
      );
    }
    // The pattern really reads the dependency list.
    expect(dependencies, contains('sqflite:'));
  });
}
