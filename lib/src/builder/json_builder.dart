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

import 'package:build/build.dart';
import 'package:fiber_json/src/builder/json_library_writer.dart';
import 'package:fiber_json/src/builder/json_part_generator.dart';

/// Writes the part of each file of `lib/` and `test/` that holds a `@Json`
/// model under `gen/json/`, in the same tree: `lib/src/task.dart` gets
/// `lib/gen/json/src/task.g.dart`, so that all the generated code of a
/// package lives in `lib/gen/`, apart from the code written by hand.
final class JsonBuilder implements Builder {
  /// The builder of the models of a package.
  const JsonBuilder();

  @override
  Map<String, List<String>> get buildExtensions => const <String, List<String>>{
    '^lib/{{}}.dart': <String>['lib/$jsonPartsFolder/{{}}.g.dart'],
    '^test/{{}}.dart': <String>['test/$jsonPartsFolder/{{}}.g.dart'],
  };

  @override
  Future<void> build(BuildStep buildStep) async {
    final input = buildStep.inputId;
    if (input.path.endsWith('.g.dart')) return;
    final source = await buildStep.readAsString(input);
    if (!(source.contains('Json(') || source.contains('JsonUnion(')) || !await buildStep.resolver.isLibrary(input)) {
      return;
    }
    final library = await buildStep.resolver.libraryFor(input);
    final part = jsonPartOf(library: library, path: input.path);
    final partPath = jsonPartPath(input.path);
    if (part == null || partPath == null) return;
    await buildStep.writeAsString(AssetId(input.package, partPath), part);
  }
}
