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

/// A `@Json` model that cannot be written, thrown by `generateJsonPart`.
///
/// It names the model and, when one is at fault, its field, with what to
/// write instead:
///
/// ```dart
/// try {
///   generateJsonPart(library: library, path: path, partPath: partPath);
/// } on JsonGenerationException catch (error) {
///   error.modelName; // Item
///   error.fieldName; // value
///   error.message; // The field value cannot be written as JSON. ...
/// }
/// ```
final class JsonGenerationException implements Exception {
  /// What cannot be written, and what to write instead.
  final String message;

  /// The name of the model at fault, or null when the fault is in no
  /// class.
  final String? modelName;

  /// The name of the field or of the constructor parameter at fault, or
  /// null when the fault is in the model as a whole.
  final String? fieldName;

  /// The element at fault, to point at its place in the source.
  final Element? element;

  /// A model that cannot be written, as [message].
  const JsonGenerationException({required this.message, this.modelName, this.fieldName, this.element});

  /// The refusal of [element], whose model and field it names.
  factory JsonGenerationException.of({required String message, required Element? element}) {
    final field = element is FieldElement || element is FormalParameterElement ? element : null;
    return JsonGenerationException(
      message: message,
      modelName: element?.thisOrAncestorOfType<InterfaceElement>()?.name,
      fieldName: field?.name,
      element: element,
    );
  }

  @override
  String toString() {
    final where = <String>[?modelName, ?fieldName].join('.');
    return 'JsonGenerationException: ${where.isEmpty ? '' : '$where: '}$message';
  }
}
