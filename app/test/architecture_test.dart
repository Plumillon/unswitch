import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Enforces the Dependency Rule on the app's imports (see
/// .agents/CLEAN_ARCHITECTURE.md). Riverpod is the DI container, so these
/// checks keep it from becoming a back door between layers. Domain and Data
/// live in pure Dart packages, which cannot import Flutter or Riverpod at all.
void main() {
  const di = 'package:unswitch_app/core/di/';
  const dataLayer = [
    'package:unswitch_core/data.dart',
    'package:unswitch_core/adapter.dart',
    'package:unswitch_adapters/',
    'package:unswitch_claude_code/',
    'package:unswitch_codex/',
    'package:unswitch_cursor/',
  ];

  const riverpod = ['package:riverpod/', 'package:flutter_riverpod/'];

  final rules = <String, List<String>>{
    'lib/data/': [...riverpod, 'package:unswitch_app/presentation/', di],
    // Presentation reaches Domain only through use case providers.
    'lib/presentation/': [...dataLayer, di],
  };
  const allowed = {
    'package:unswitch_app/core/di/use_case_providers.dart',
    // Platform bridges of the presentation layer itself.
    'package:unswitch_app/core/di/presentation_providers.dart',
  };

  for (final MapEntry(key: layer, value: forbidden) in rules.entries) {
    test('$layer respects the Dependency Rule', () {
      final violations = <String>[];
      for (final file in _dartFiles(layer)) {
        for (final import in _imports(file)) {
          if (allowed.contains(import)) continue;
          if (forbidden.any(import.startsWith)) {
            violations.add('${file.path} → $import');
          }
        }
      }
      expect(violations, isEmpty);
    });
  }

  test('providers are declared in lib/core/di/ only, notifiers excepted', () {
    final declaring = [
      for (final file in _dartFiles('lib/'))
        if (!file.path.contains('/core/di/') &&
            !file.path.endsWith('_notifier.dart') &&
            RegExp(r'\bProvider<').hasMatch(file.readAsStringSync()))
          file.path,
    ];
    expect(declaring, isEmpty);
  });
}

Iterable<File> _dartFiles(String dir) {
  final root = Directory(dir);
  if (!root.existsSync()) return const [];
  return root
      .listSync(recursive: true)
      .whereType<File>()
      .where((f) => f.path.endsWith('.dart') && !f.path.endsWith('.g.dart'));
}

final _directive = RegExp(
  r'''^\s*(?:import|export)\s+['"]([^'"]+)['"]''',
  multiLine: true,
);

/// Import URIs of [file], relative ones resolved to `package:unswitch_app/...`.
Iterable<String> _imports(File file) sync* {
  final base = Uri.file(file.absolute.path);
  final lib = Uri.directory(Directory('lib').absolute.path);
  for (final match in _directive.allMatches(file.readAsStringSync())) {
    final uri = match.group(1)!;
    if (uri.contains(':')) {
      yield uri;
    } else {
      final resolved = base.resolve(uri).toFilePath();
      yield 'package:unswitch_app/${resolved.substring(lib.toFilePath().length)}';
    }
  }
}
