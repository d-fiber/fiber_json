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

import 'package:analyzer/dart/element/element.dart';
import 'package:fiber_json/src/builder/json_generation_exception.dart';
import 'package:fiber_json/src/builder/json_part_generator.dart';
import 'package:source_gen/source_gen.dart';

/// The part of [library], the file [path] relative to the root of its
/// package, written at [jsonPartPath], or null when it holds no `@Json`
/// model or when [path] is neither in `lib/` nor in `test/`.
///
/// It is `generateJsonPart` as the builder calls it, and it throws an
/// [InvalidGenerationSourceError] that points at the element at fault, so
/// that `build_runner` shows its place in the source.
String? jsonPartOf({required LibraryElement library, required String path}) {
  final partPath = jsonPartPath(path);
  if (partPath == null) return null;
  try {
    return generateJsonPart(library: library, path: path, partPath: partPath);
  } on JsonGenerationException catch (error) {
    throw InvalidGenerationSourceError(error.message, element: error.element);
  }
}
