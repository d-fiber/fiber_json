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

/// The generator of `fiber_json`, to write the `fromJson` and the `toJson`
/// of the `@Json` models of a library without `build_runner`, such as from
/// a command line tool that resolves the library with `package:analyzer`.
///
/// ```dart
/// import 'dart:io';
///
/// import 'package:analyzer/dart/analysis/analysis_context_collection.dart';
/// import 'package:analyzer/dart/analysis/results.dart';
/// import 'package:fiber_json/generator.dart';
///
/// Future<void> main() async {
///   final root = Directory.current.path;
///   final collection = AnalysisContextCollection(includedPaths: [root]);
///   final session = collection.contextFor(root).currentSession;
///   final result = await session.getResolvedLibrary('$root/lib/task.dart');
///   if (result is! ResolvedLibraryResult) return;
///   final part = generateJsonPart(
///     library: result.element,
///     path: 'lib/task.dart',
///     partPath: 'lib/task.g.dart',
///   );
///   if (part != null) File('$root/lib/task.g.dart').writeAsStringSync(part);
/// }
/// ```
///
/// The builder of `package:fiber_json/builder.dart` calls the same
/// function, so both write the same part.
library;

export 'package:fiber_json/src/builder/json_generation_exception.dart';
export 'package:fiber_json/src/builder/json_part_generator.dart' show generateJsonPart, jsonPageWidth;
