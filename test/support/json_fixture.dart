// Copyright (C) 2026 Fiber
//
// All rights reserved. This script, including its code and logic, is the
// exclusive property of Fiber. Redistribution, reproduction,
// or modification of any part of this script is strictly prohibited
// without prior written permission from Fiber.
//
// Conditions of use:
// - The code may not be copied, duplicated, or used, in whole or in part,
//   for any purpose without explicit authorization.
// - Redistribution of this code, with or without modification, is not
//   permitted unless expressly agreed upon by Fiber.
// - The name "Fiber" and any associated branding, logos, or
//   trademarks may not be used to endorse or promote derived products
//   or services without prior written approval.
//
// Disclaimer:
// THIS SCRIPT AND ITS CODE ARE PROVIDED "AS IS" WITHOUT WARRANTY OF ANY KIND,
// EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO WARRANTIES OF MERCHANTABILITY,
// FITNESS FOR A PARTICULAR PURPOSE, OR NON-INFRINGEMENT. IN NO EVENT SHALL
// Fiber BE LIABLE FOR ANY DIRECT, INDIRECT, INCIDENTAL, SPECIAL,
// EXEMPLARY, OR CONSEQUENTIAL DAMAGES (INCLUDING BUT NOT LIMITED TO LOSS OF USE,
// DATA, PROFITS, OR BUSINESS INTERRUPTION) ARISING OUT OF OR RELATED TO THE USE
// OR INABILITY TO USE THIS SCRIPT, EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.
//
// Unauthorized copying or reproduction of this script, in whole or in part,
// is a violation of applicable intellectual property laws and will result
// in legal action.

import 'dart:convert';
import 'dart:io';

import 'package:analyzer/dart/analysis/analysis_context.dart';
import 'package:analyzer/dart/analysis/analysis_context_collection.dart';
import 'package:analyzer/dart/analysis/results.dart';
import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/diagnostic/diagnostic.dart';
import 'package:fiber_json/src/builder/json_library_writer.dart';
import 'package:fiber_json/src/builder/json_part_generator.dart';
import 'package:path/path.dart' as p;
import 'package:source_gen/source_gen.dart';

/// What the builder did with a model: the part it wrote, or the message of
/// its refusal, and the errors of the library once the part is written.
final class JsonBuildOutcome {
  /// The `.g.dart` written, or null.
  final String? part;

  /// The message of the refusal of the builder, or null.
  final String? refusal;

  /// The errors and the warnings of the library and of its part.
  final List<String> problems;

  const JsonBuildOutcome({required this.part, required this.refusal, required this.problems});

  @override
  String toString() => refusal ?? '${problems.join('\n')}\n$part';
}

/// A package `app` in a temporary folder, which depends on `fiber_json`,
/// to run the builder on a model written by a test.
final class JsonFixture {
  final String root;
  final AnalysisContext _context;
  var _files = 0;

  JsonFixture._({required this.root, required this._context});

  /// A new package, to [dispose] after the tests.
  factory JsonFixture.create() {
    final root = Directory.systemTemp.createTempSync('json_fixture').resolveSymbolicLinksSync();
    final config = File('.dart_tool/package_config.json').absolute;
    final json = jsonDecode(config.readAsStringSync()) as Map<String, Object?>;
    final packages = <Object?>[
      for (final package in json['packages']! as List<Object?>)
        <String, Object?>{
          ...package! as Map<String, Object?>,
          'rootUri': '${config.uri.resolve('${(package as Map<String, Object?>)['rootUri']}')}',
        },
      <String, Object?>{'name': 'app', 'rootUri': '../', 'packageUri': 'lib/'},
      <String, Object?>{'name': 'shared', 'rootUri': '../shared/', 'packageUri': 'lib/'},
    ];
    File(p.join(root, '.dart_tool', 'package_config.json'))
      ..createSync(recursive: true)
      ..writeAsStringSync(jsonEncode(<String, Object?>{'configVersion': 2, 'packages': packages}));
    File(p.join(root, 'pubspec.yaml')).writeAsStringSync('name: app\n');
    final collection = AnalysisContextCollection(includedPaths: <String>[root]);
    return JsonFixture._(root: root, context: collection.contextFor(root));
  }

  void dispose() => Directory(root).deleteSync(recursive: true);

  /// The `.g.dart` the builder writes for [body], below the import of
  /// `fiber_json` and the part, or the message of its refusal.
  Future<String> build(String body, {bool isPartWritten = true}) async {
    final outcome = await compile(body, isPartWritten: isPartWritten, isWritingPart: false);
    return outcome.part ?? outcome.refusal ?? 'no part';
  }

  /// Runs the builder on [body], below the import of `fiber_json` and the
  /// part, then writes the part and collects the errors of the library.
  /// [files] are other files of `lib/`, by name, which [body] may import as
  /// `package:app/<name>`; a name that starts with `shared/` is a file of
  /// another package, `package:shared/<name>`. [imports] are written below
  /// the one of `fiber_json`, which is [jsonImport]. The library is named
  /// [name], or a new name.
  Future<JsonBuildOutcome> compile(
    String body, {
    String? name,
    bool isPartWritten = true,
    bool isWritingPart = true,
    String jsonImport = "import 'package:fiber_json/fiber_json.dart';",
    String imports = '',
    Map<String, String> files = const <String, String>{},
  }) async {
    final library = name ?? 'model${_files++}';
    final path = p.join(root, 'lib', '$library.dart');
    final relativePath = p.posix.join('lib', '$library.dart');
    final relativePartPath = jsonPartPath(relativePath)!;
    final partUri = p.posix.relative(relativePartPath, from: p.posix.dirname(relativePath));
    for (final MapEntry(key: file, value: source) in files.entries) {
      _write(
        path: file.startsWith('shared/') ? p.join(root, 'shared', 'lib', file.substring(7)) : p.join(root, 'lib', file),
        source: source,
      );
    }
    _write(
      path: path,
      source:
          '$jsonImport\n$imports\n'
          "${isPartWritten ? "part '$partUri';\n\n" : ''}$body\n",
    );
    await _context.applyPendingFileChanges();
    final result = await _context.currentSession.getResolvedLibrary(path);
    if (result is! ResolvedLibraryResult) {
      return JsonBuildOutcome(part: null, refusal: '$result', problems: const []);
    }
    final String? part;
    try {
      part = jsonPartOf(library: result.element, path: relativePath);
    } on InvalidGenerationSourceError catch (error) {
      return JsonBuildOutcome(part: null, refusal: error.message, problems: const []);
    }
    if (!isWritingPart) {
      return JsonBuildOutcome(part: part, refusal: null, problems: const []);
    }
    final partPath = p.joinAll(<String>[root, ...p.posix.split(relativePartPath)]);
    if (part != null) {
      _write(path: partPath, source: part);
      await _context.applyPendingFileChanges();
    }
    final problems = <String>[
      for (final file in <String>[path, if (part != null) partPath])
        for (final diagnostic in await _diagnosticsOf(file))
          if (diagnostic.severity != Severity.info) '${p.basename(file)}: ${diagnostic.message}',
    ];
    return JsonBuildOutcome(part: part, refusal: null, problems: problems);
  }

  /// The library [path], relative to the root of the package, which holds
  /// [source], resolved by the analyzer.
  Future<LibraryElement> resolve({required String path, required String source}) async {
    final file = p.joinAll(<String>[root, ...p.posix.split(path)]);
    _write(path: file, source: source);
    await _context.applyPendingFileChanges();
    final result = await _context.currentSession.getResolvedLibrary(file);
    return (result as ResolvedLibraryResult).element;
  }

  void _write({required String path, required String source}) {
    File(path)
      ..createSync(recursive: true)
      ..writeAsStringSync(source);
    _context.changeFile(path);
  }

  Future<List<Diagnostic>> _diagnosticsOf(String path) async {
    final result = await _context.currentSession.getErrors(path);
    return result is ErrorsResult ? result.diagnostics : const <Diagnostic>[];
  }
}
