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
import 'package:analyzer/dart/element/nullability_suffix.dart';
import 'package:analyzer/dart/element/type.dart';
import 'package:fiber_json/src/builder/read/json_type_refusal.dart';

/// How the library of a model names the classes its part uses: `Tag`, or
/// `t.Tag` when the library imports it with a prefix.
final class JsonVisibleNames {
  /// The library of the models.
  final LibraryElement library;

  /// The names seen by [library].
  const JsonVisibleNames(this.library);

  /// The prefix of the names of `fiber_json` in [library], such as `json.`,
  /// or empty; null when [library] does not see `JsonType`.
  String? get jsonPrefix {
    final fragment = library.firstFragment;
    if (_isJsonType(fragment.scope.lookup('JsonType').getter)) return '';
    for (final prefix in fragment.prefixes) {
      if (_isJsonType(prefix.scope.lookup('JsonType').getter)) return '${prefix.name}.';
    }
    return null;
  }

  /// The name of [element] in the code of [library], or a
  /// [JsonTypeRefusal] when [library] does not import it.
  String nameOf(Element element) {
    final name = element.name!;
    final fragment = library.firstFragment;
    if (_same(found: fragment.scope.lookup(name).getter, element: element)) return name;
    for (final prefix in fragment.prefixes) {
      if (_same(found: prefix.scope.lookup(name).getter, element: element)) return '${prefix.name}.$name';
    }
    throw JsonTypeRefusal(
      '$name comes from ${element.library?.uri}, which the file of the model '
      'does not import: import it, so its part can name it.',
    );
  }

  /// [type] written as the code of [library] names it.
  String typeCode(DartType type) {
    final question = type.nullabilitySuffix == NullabilitySuffix.question ? '?' : '';
    return switch (type) {
      DynamicType() => 'dynamic',
      InterfaceType(:final element, :final typeArguments) =>
        '${nameOf(element)}'
            '${typeArguments.isEmpty ? '' : '<${typeArguments.map(typeCode).join(', ')}>'}'
            '$question',
      RecordType(:final positionalFields, :final namedFields) =>
        '(${<String>[for (final field in positionalFields) typeCode(field.type), if (namedFields.isNotEmpty) '{${namedFields.map((field) => '${typeCode(field.type)} ${field.name}').join(', ')}}'].join(', ')}${positionalFields.length == 1 && namedFields.isEmpty ? ',' : ''})$question',
      _ => type.getDisplayString(),
    };
  }

  static bool _same({required Element? found, required Element element}) =>
      found != null && found.baseElement == element.baseElement;

  static bool _isJsonType(Element? element) =>
      element is ClassElement &&
      element.name == 'JsonType' &&
      '${element.library.uri}'.startsWith('package:fiber_json/');
}
