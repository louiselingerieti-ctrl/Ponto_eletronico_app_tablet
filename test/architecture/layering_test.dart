import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

final _import = RegExp(r'''^\s*(?:import|export)\s+['"]([^'"]+)['"]''', multiLine: true);

/// Pacotes de infraestrutura proibidos em domain/ e application/.
const _forbiddenInCore = [
  'package:flutter/',
  'package:flutter_riverpod/',
  'package:riverpod/',
  'package:drift/',
  'package:sqlite3/',
  'package:dio/',
  'package:flutter_secure_storage/',
  'package:path_provider/',
  'dart:io',
  'dart:ui',
  'dart:ffi',
  // Canal nativo do motor e câmera: só nas bordas (adapters/app). O núcleo usa package:face_engine/core.dart.
  'package:face_engine/face_engine.dart',
  'package:camera/',
];

Iterable<File> _dartFilesUnder(String segment) => Directory('lib')
    .listSync(recursive: true)
    .whereType<File>()
    .where((f) => f.path.endsWith('.dart'))
    .where((f) => f.path.replaceAll(r'\', '/').contains('/$segment/'));

List<String> _imports(File f) =>
    _import.allMatches(f.readAsStringSync()).map((m) => m.group(1)!).toList();

void main() {
  test('domain/ e application/ não importam Flutter, SQL, HTTP nem plataforma', () {
    final violations = <String>[];
    for (final layer in ['domain', 'application']) {
      for (final f in _dartFilesUnder(layer)) {
        for (final imp in _imports(f)) {
          if (_forbiddenInCore.any(imp.startsWith)) violations.add('${f.path} -> $imp');
        }
      }
    }
    expect(violations, isEmpty);
    expect(_dartFilesUnder('domain'), isNotEmpty, reason: 'o teste precisa enxergar arquivos');
  });

  test('domain/ não depende de application/ nem de adapters/', () {
    final violations = <String>[];
    for (final f in _dartFilesUnder('domain')) {
      for (final imp in _imports(f)) {
        if (imp.contains('/application/') || imp.contains('/adapters/') ||
            imp.contains('infrastructure/')) {
          violations.add('${f.path} -> $imp');
        }
      }
    }
    expect(violations, isEmpty);
  });

  test('application/ não depende de adapters/ nem de infrastructure/', () {
    final violations = <String>[];
    for (final f in _dartFilesUnder('application')) {
      for (final imp in _imports(f)) {
        if (imp.contains('/adapters/') || imp.contains('infrastructure/')) {
          violations.add('${f.path} -> $imp');
        }
      }
    }
    expect(violations, isEmpty);
  });
}
