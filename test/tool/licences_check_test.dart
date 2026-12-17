// The licence check run by GitHub Actions (tool/licences/check.dart, #127).
import 'package:flutter_test/flutter_test.dart';

import '../../tool/licences/check.dart';

const _notices = [
  {
    'packages': ['Noto Sans'],
    'file': 'assets/fonts/OFL.txt',
  },
  {
    'packages': ['AndroidX'],
    'file': 'assets/licences/apache-2.0.txt',
    'covers': ['androidx.'],
  },
];

const _found = Found(
  packages: {'uuid': Licence('MIT', 'abc')},
  android: {'androidx.core:core': 'Apache-2.0'},
  assets: ['assets/fonts/NotoSans-Regular.ttf'],
);

Map<String, Object?> _baseline() => {
  'packages': {
    'uuid': {'licence': 'MIT', 'sha256': 'abc'},
  },
  'android': {'androidx.core:core': 'Apache-2.0'},
  'assets': {'assets/fonts/NotoSans-Regular.ttf': 'Noto Sans'},
};

List<String> _check(Found found, {Map<String, Object?>? baseline}) =>
    licenceProblems(
      found,
      baseline: baseline ?? _baseline(),
      notices: _notices,
      exists: (_) => true,
    );

void main() {
  test('passes when everything is reviewed', () {
    expect(_check(_found), isEmpty);
  });

  test('flags a new package, a changed licence and an unknown one', () {
    Found packages(Map<String, Licence> p) =>
        Found(packages: p, android: _found.android, assets: _found.assets);
    expect(
      _check(
        packages({..._found.packages, 'new_one': const Licence('MIT', 'x')}),
      ),
      [contains('new_one')],
    );
    expect(_check(packages({'uuid': const Licence('GPL', 'zzz')})), [
      contains('uuid'),
    ]);
    final unknown = _baseline()
      ..['packages'] = {
        'uuid': {'licence': unknownLicence, 'sha256': 'abc'},
      };
    expect(_check(_found, baseline: unknown), [contains('uuid')]);
  });

  test('flags Android libraries that are new, or have no notice', () {
    final found = Found(
      packages: _found.packages,
      android: const {
        'androidx.core:core': 'Apache-2.0',
        'com.other:lib': 'MIT',
      },
      assets: _found.assets,
    );
    expect(_check(found), [contains('com.other:lib')]);
    final reviewed = _baseline()
      ..['android'] = {
        'androidx.core:core': 'Apache-2.0',
        'com.other:lib': 'MIT',
      };
    expect(_check(found, baseline: reviewed), [
      allOf(contains('com.other:lib'), contains('notice')),
    ]);
  });

  test('flags an asset nobody reviewed, or whose notice is missing', () {
    final found = Found(
      packages: _found.packages,
      android: _found.android,
      assets: const ['assets/fonts/NotoSans-Regular.ttf', 'assets/fonts/X.ttf'],
    );
    expect(_check(found), [contains('X.ttf')]);
    final wrong = _baseline()
      ..['assets'] = {'assets/fonts/NotoSans-Regular.ttf': 'Roboto'};
    expect(_check(_found, baseline: wrong), [contains('Roboto')]);
  });

  test('without the Gradle list, Android libraries are not checked', () {
    expect(
      _check(
        Found(packages: _found.packages, android: null, assets: _found.assets),
      ),
      isEmpty,
    );
  });

  test('reads the resolved versions from Gradle', () {
    expect(
      gradleLibraries('''
+--- androidx.core:core:1.0.0 -> 1.19.0 (*)
|    \\--- org.jspecify:jspecify:1.0.0
+--- androidx.annotation:annotation:{strictly 1.2.0} -> 1.11.0 (c)
+--- project :url_launcher_android
\\--- io.flutter:flutter_embedding_release:1.0.0-abc
'''),
      {
        'androidx.core:core': '1.19.0',
        'org.jspecify:jspecify': '1.0.0',
        'androidx.annotation:annotation': '1.11.0',
      },
    );
  });

  test('recognises the common licences, and says when it cannot', () {
    expect(
      licenceKind('Permission is hereby granted, free of charge, to any'),
      'MIT',
    );
    expect(licenceKind('Redistribution and use in source and binary'), 'BSD');
    expect(licenceKind('Something else'), unknownLicence);
  });
}
