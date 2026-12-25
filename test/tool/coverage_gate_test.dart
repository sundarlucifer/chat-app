import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../../tool/coverage_gate.dart';

String record(String path, {required int hit, required int found}) {
  final lines = [
    for (var i = 0; i < found; i++) 'DA:${i + 1},${i < hit ? 1 : 0}',
  ];
  return ['SF:$path', ...lines, 'end_of_record', ''].join('\n');
}

void main() {
  group('measureCoverage', () {
    test('adds up the lines of every hand-written file', () {
      final coverage = measureCoverage(
        record('lib/a.dart', hit: 3, found: 4) +
            record('lib/core/b.dart', hit: 0, found: 6),
      );

      expect(coverage.hit, 3);
      expect(coverage.found, 10);
      expect(coverage.percent, 30);
    });

    test('leaves out generated files', () {
      final coverage = measureCoverage(
        record('lib/a.dart', hit: 1, found: 1) +
            record('lib/core/db/db.g.dart', hit: 0, found: 50) +
            record('lib/core/db/chats.drift.dart', hit: 0, found: 50),
      );

      expect(coverage.found, 1);
    });

    test('passes at exactly the threshold', () {
      final coverage = measureCoverage(record('lib/a.dart', hit: 8, found: 10));

      expect(coverage.passes, isTrue);
    });

    test('fails just below the threshold', () {
      final coverage = measureCoverage(
        record('lib/a.dart', hit: 799, found: 1000),
      );

      expect(coverage.passes, isFalse);
      expect(coverage.summary, contains('79.9%'));
    });

    test('never rounds a failing figure up to the threshold', () {
      final coverage = measureCoverage(
        record('lib/a.dart', hit: 7999, found: 10000),
      );

      expect(coverage.summary, contains('79.9%'));
    });

    test('fails when no lines were measured', () {
      expect(measureCoverage('').passes, isFalse);
    });

    test('lists files with missed lines, most missed first', () {
      final coverage = measureCoverage(
        record('lib/full.dart', hit: 2, found: 2) +
            record('lib/some.dart', hit: 1, found: 2) +
            record('lib/none.dart', hit: 0, found: 5),
      );

      expect(coverage.missed, {'lib/none.dart': 5, 'lib/some.dart': 1});
      expect(coverage.missed.keys.first, 'lib/none.dart');
    });
  });

  group('importsFor', () {
    late Directory lib;

    setUp(() {
      lib = Directory.systemTemp.createTempSync('coverage_gate');
      addTearDown(() => lib.deleteSync(recursive: true));
    });

    void write(String path, String content) => File('${lib.path}/$path')
      ..createSync(recursive: true)
      ..writeAsStringSync(content);

    test('imports every library, including ones no test mentions', () {
      write('main.dart', 'void main() {}');
      write('core/orphan.dart', 'int one() => 1;');
      write('core/notes.txt', 'not dart');

      final source = importsFor(lib, package: 'app');

      expect(
        source,
        contains(
          "import 'package:app/core/orphan.dart';\n"
          "import 'package:app/main.dart';\n",
        ),
      );
      expect(source, isNot(contains('notes.txt')));
      expect(source, contains('void main() {}'));
    });

    test('skips part files and generated files', () {
      write('a.dart', "part 'a_part.dart';");
      write('a_part.dart', "part of 'a.dart';");
      write('a.g.dart', "part of 'a.dart';");
      write('b.drift.dart', 'class B {}');

      final source = importsFor(lib, package: 'app');

      expect(source, contains('package:app/a.dart'));
      expect(source, isNot(contains('a_part.dart')));
      expect(source, isNot(contains('a.g.dart')));
      expect(source, isNot(contains('b.drift.dart')));
    });
  });
}
