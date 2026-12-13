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
import 'package:fiber_json/src/runtime/json_type.dart';

/// An enum, written as the name of its value, or as the text or the number
/// that `@JsonValue` gives it.
///
/// ```dart
/// enum Status {
///   todo,
///   @JsonValue('in_progress')
///   inProgress,
/// }
///
/// const JsonEnum<Status>(values: Status.values, names: {Status.inProgress: 'in_progress'});
/// ```
///
/// A text or a number that names no value is a
/// [JsonErrorCode.unknownValue] that lists the known ones, unless there is
/// a [fallback], which it then reads as.
final class JsonEnum<T extends Enum> extends JsonType<T> {
  /// Every value of the enum.
  final List<T> values;

  /// The values written otherwise than by their name.
  final Map<T, Object> names;

  /// The value that an unknown text or number reads as, such as a value
  /// a newer server added. Another type, such as `true`, is still a
  /// [JsonErrorCode.wrongType].
  final T? fallback;

  /// The enum of [values], with the [names] of `@JsonValue` and the
  /// [fallback] of `@JsonFallback`.
  const JsonEnum({required this.values, this.names = const {}, this.fallback});

  @override
  T decode(Object? json) {
    for (final value in values) {
      if (encode(value) == json) return value;
    }
    final fallback = this.fallback;
    if (fallback != null && (json is String || json is num)) return fallback;
    if (json is! String && json is! int) {
      throw JsonException.wrongType(expected: 'a text or a number', found: json);
    }
    throw JsonException(
      code: JsonErrorCode.unknownValue,
      message:
          'expected one of ${values.map(encode).join(', ')}, found '
          '${JsonException.describe(json)}',
    );
  }

  @override
  Object encode(T value) => names[value] ?? value.name;
}
