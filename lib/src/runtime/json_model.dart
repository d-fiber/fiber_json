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

import 'package:fiber_json/src/runtime/json_exception.dart';
import 'package:fiber_json/src/runtime/json_reading.dart';
import 'package:fiber_json/src/runtime/json_type.dart';

/// A class with a `fromJson` and a `toJson`, written as an object: a
/// `@Json` model, or any class that follows the same two signatures.
///
/// ```dart
/// final tag = JsonModel<Tag>(
///   decode: Tag.fromJson,
///   encode: (tag) => tag.toJson(),
/// );
/// ```
final class JsonModel<T> extends JsonType<T> {
  final T Function(Map<String, Object?> json) _decode;

  final Map<String, Object?> Function(T value) _encode;

  /// The model that [decode] reads and [encode] writes.
  const JsonModel({
    required T Function(Map<String, Object?> json) decode,
    required Map<String, Object?> Function(T value) encode,
  }) : _decode = decode,
       _encode = encode;

  @override
  T decode(Object? json) => _decode(jsonObjectOf(json));

  @override
  Object? encode(T value) => _encode(value);

  /// The model that [create] makes from [json], for the `fromJson` the
  /// builder writes.
  ///
  /// [json] may be anything `jsonDecode` gives: a value that is not an
  /// object is a [JsonErrorCode.wrongType] at `$`, and what [create] throws
  /// other than a [JsonException], such as an assertion of the constructor,
  /// is a [JsonErrorCode.invalidValue] that keeps it as its cause. The
  /// object counts as one level of `Json.maxDepth`.
  static M readObject<M>({required Object? json, required M Function(Map<String, Object?> json) create}) {
    final object = jsonObjectOf(json);
    final depth = jsonDepth;
    jsonDepth = enterJsonLevel(depth);
    try {
      return create(object);
    } on Object catch (error, stack) {
      Error.throwWithStackTrace(jsonFaultOf(error: error, stack: stack), stack);
    } finally {
      jsonDepth = depth;
    }
  }

  /// The object that [entries] writes for [value], for the `toJson` the
  /// builder writes.
  ///
  /// What [entries] throws other than a [JsonException] is a
  /// [JsonErrorCode.invalidValue] that keeps it as its cause. The object
  /// counts as one level of `Json.maxDepth`, which stops a cycle of
  /// objects.
  static Map<String, Object?> writeObject<M>({
    required M value,
    required Map<String, Object?> Function(M value) entries,
  }) {
    final depth = jsonDepth;
    jsonDepth = enterJsonLevel(depth);
    try {
      return entries(value);
    } on Object catch (error, stack) {
      Error.throwWithStackTrace(jsonFaultOf(error: error, stack: stack), stack);
    } finally {
      jsonDepth = depth;
    }
  }

  /// Throws the [JsonErrorCode.unknownValue] of a [tag] at [key] that
  /// names none of the cases of a `@JsonUnion`, which are [tags].
  static Never unknownTag({required String key, required String tag, required List<String> tags}) =>
      throw JsonException(
        code: JsonErrorCode.unknownValue,
        message:
            'expected one of ${tags.join(', ')}, found '
            '${JsonException.describe(tag)}',
      ).atKey(key);
}
