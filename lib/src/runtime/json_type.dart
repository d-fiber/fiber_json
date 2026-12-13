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

/// How a type of Dart is written in JSON, both ways: [decode] reads it from
/// what `jsonDecode` gives, [encode] writes what `jsonEncode` takes.
///
/// The builder composes them for each field, such as
/// `JsonList<Tag>(JsonModel<Tag>(...))` for a `List<Tag>`. A type the
/// builder does not know is written by extending this class, then
/// annotating the field with it:
///
/// ```dart
/// final class CentsJson extends JsonType<Money> {
///   const CentsJson();
///
///   @override
///   Money decode(Object? json) => Money(const JsonInt().decode(json));
///
///   @override
///   Object? encode(Money value) => value.minorUnits;
/// }
///
/// @Json()
/// final class Product {
///   @CentsJson()
///   final Money price;
///   ...
/// }
/// ```
///
/// The annotation also applies to the items of a `List<Money>`, a
/// `Set<Money>` or a `Map<String, Money>`. A [decode] throws a
/// [JsonException] for a value it cannot read, such as
/// `JsonException.wrongType(expected: 'a number', found: json)`, and the
/// model adds the key at fault.
abstract base class JsonType<T> {
  /// A type of JSON, held in a constant.
  const JsonType();

  /// Whether `null`, or a missing key, is a value of this type.
  bool get isNullAccepted => false;

  /// The value of Dart that [json] writes, or a [JsonException].
  T decode(Object? json);

  /// The JSON that writes [value], or a [JsonException] for a value JSON
  /// cannot write, such as `NaN`.
  Object? encode(T value);

  /// The value of [key] in [json], for the `fromJson` the builder writes.
  ///
  /// [orElse] gives the value when [key] is missing: the default of the
  /// parameter of the constructor. It also gives it when [key] is `null`
  /// and the type does not [isNullAccepted], so a `null` stays `null` for a
  /// nullable field. Without it, a missing key is a
  /// [JsonErrorCode.missingKey], unless the type [isNullAccepted].
  ///
  /// What [decode] throws names [key]: a `FormatException` of a `JsonType`
  /// or an assertion of a constructor becomes a
  /// [JsonErrorCode.invalidValue].
  T read({required Map<String, Object?> json, required String key, T Function()? orElse}) {
    final value = json[key];
    final isMissing = value == null && !json.containsKey(key);
    if (orElse != null && (isMissing || (value == null && !isNullAccepted))) {
      return orElse();
    }
    if (isMissing && !isNullAccepted) {
      throw JsonException(code: JsonErrorCode.missingKey, message: 'the key "$key" is missing').atKey(key);
    }
    try {
      return decode(value);
    } on Object catch (error, stack) {
      throwInside(error: error, stack: stack, inside: (fault) => fault.atKey(key));
    }
  }

  /// [value] encoded, for the `toJson` the builder writes: what [encode]
  /// throws names [key], and anything other than a [JsonException], such
  /// as an error of a hand-written `toJson`, becomes a
  /// [JsonErrorCode.invalidValue].
  Object? write({required T value, required String key}) {
    try {
      return encode(value);
    } on Object catch (error, stack) {
      Error.throwWithStackTrace(jsonFaultOf(error: error, stack: stack).atKey(key), stack);
    }
  }
}
