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

import 'dart:io';

import 'package:analyzer/dart/analysis/analysis_context_collection.dart';
import 'package:analyzer/dart/analysis/results.dart';
import 'package:fiber_json/generator.dart';
import 'package:fiber_json/src/builder/json_part_generator.dart' show jsonPartPath;
import 'package:path/path.dart' as p;

/// Writes the parts of the models of the tests under `test/gen/json/`
/// with `generateJsonPart`, as the builder does:
/// `dart run test/support/models/generate_models.dart`.
Future<void> main() async {
  for (final entry in (await generatedModels()).entries) {
    File(entry.key)
      ..createSync(recursive: true)
      ..writeAsStringSync(entry.value);
  }
}

/// The part of each model of this folder and of its subfolders, by the
/// path where the builder writes it.
Future<Map<String, String>> generatedModels() async {
  final root = p.normalize(p.absolute('.'));
  final folder = p.join(root, 'test', 'support', 'models');
  final collection = AnalysisContextCollection(includedPaths: <String>[folder]);
  final session = collection.contextFor(folder).currentSession;
  final parts = <String, String>{};
  final files =
      Directory(folder)
          .listSync(recursive: true)
          .whereType<File>()
          .where((file) => file.path.endsWith('.dart'))
          .toList()
        ..sort((a, b) => a.path.compareTo(b.path));
  for (final file in files) {
    final result = await session.getResolvedLibrary(file.path);
    if (result is! ResolvedLibraryResult) continue;
    final path = p.posix.joinAll(p.split(p.relative(file.path, from: root)));
    final partPath = jsonPartPath(path)!;
    final part = generateJsonPart(library: result.element, path: path, partPath: partPath);
    if (part != null) parts[p.joinAll(<String>[root, ...p.posix.split(partPath)])] = part;
  }
  return parts;
}
