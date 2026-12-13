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
import 'package:fiber_json/src/builder/read/json_model_reader.dart';
import 'package:fiber_json/src/builder/read/json_visible_names.dart';
import 'package:fiber_json/src/builder/spec/json_model_spec.dart';
import 'package:fiber_json/src/builder/write/json_writer.dart';
import 'package:path/path.dart' as p;
import 'package:source_gen/source_gen.dart';

/// The folder, under `lib/` and under `test/`, that holds the parts the
/// builder writes, in the same tree as the files they belong to.
const String jsonPartsFolder = 'gen/json';

/// The path of the part of the file [path], both relative to the root of
/// the package: `lib/src/task.dart` gives `lib/gen/json/src/task.g.dart`,
/// and `test/models/task.dart` gives `test/gen/json/models/task.g.dart`.
/// Null when [path] is neither in `lib/` nor in `test/`.
String? jsonPartPath(String path) {
  final parts = p.posix.split(path);
  if (parts.length < 2 || !(parts.first == 'lib' || parts.first == 'test')) {
    return null;
  }
  return p.posix.joinAll(<String>[
    parts.first,
    ...p.posix.split(jsonPartsFolder),
    ...parts.skip(1).take(parts.length - 2),
    '${p.posix.basenameWithoutExtension(parts.last)}.g.dart',
  ]);
}

/// The part of [library], the file [path] relative to the root of its
/// package, written at [jsonPartPath], or null when it holds no `@Json`
/// model.
///
/// It throws an [InvalidGenerationSourceError] when a model cannot be
/// written, or when the library does not declare the part where the
/// builder writes it.
String? jsonPartOf({required LibraryElement library, required String path}) {
  final fileName = p.posix.basename(path);
  final partPath = jsonPartPath(path);
  if (partPath == null) return null;
  final partUri = p.posix.relative(partPath, from: p.posix.dirname(path));
  final partOf = p.posix.relative(path, from: p.posix.dirname(partPath));
  final models = <JsonModelSpec>[];
  final unions = <JsonUnionSpec>[];
  final names = JsonVisibleNames(library);
  for (final element in <InterfaceElement>[
    ...library.classes,
    ...library.enums,
    ...library.mixins,
    ...library.extensionTypes,
  ]) {
    final union = JsonModelReader.unionAnnotationOf(element);
    final annotation = union ?? JsonModelReader.jsonAnnotationOf(element);
    if (annotation == null) continue;
    final prefix = names.jsonPrefix;
    if (prefix == null) {
      throw InvalidGenerationSourceError(
        '$fileName imports fiber_json without JsonType, which its part '
        'needs: import it without show or hide.',
        element: element,
      );
    }
    final reader = JsonModelReader(prefix: prefix, names: names);
    _checkPart(library: library, element: element, fileName: fileName, partUri: partUri);
    if (union != null) {
      unions.add(reader.readUnion(element: element, annotation: union.computeConstantValue()!, library: library));
      continue;
    }
    models.add(reader.read(element: element, annotation: annotation.computeConstantValue()!));
  }
  return models.isEmpty && unions.isEmpty
      ? null
      : writeJsonPart(fileName: fileName, partOf: partOf, models: models, unions: unions);
}

/// Refuses [library], the file [fileName] that holds the model [element],
/// when it does not declare its part at [partUri], with the line to write.
void _checkPart({
  required LibraryElement library,
  required InterfaceElement element,
  required String fileName,
  required String partUri,
}) {
  final expected = library.uri.resolve(partUri);
  final declared = <String>[
    for (final part in library.firstFragment.partIncludes)
      if (part.uri case DirectiveUriWithRelativeUriString(:final relativeUriString)) relativeUriString,
  ];
  if (declared.any((uri) => library.uri.resolve(uri) == expected)) return;
  final former = '${p.posix.basenameWithoutExtension(fileName)}.g.dart';
  if (declared.contains(former)) {
    throw InvalidGenerationSourceError(
      "$fileName declares part '$former', next to it, where the builder "
      'wrote the code of its models before it moved under $jsonPartsFolder/: '
      "replace it with part '$partUri'; and delete $former.",
      element: element,
    );
  }
  throw InvalidGenerationSourceError(
    "$fileName holds the @Json model ${element.name}: add part '$partUri'; "
    'below its imports.',
    element: element,
  );
}
