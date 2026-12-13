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

import 'package:fiber_json/src/annotation/json.dart';
import 'package:fiber_json/src/runtime/json_exception.dart';

/// How many objects and lists are being read or written: each one saves
/// it, raises it with [enterJsonLevel] and puts the saved value back in a
/// `finally`, so that a fault deep inside, even a stack overflow that
/// skipped some `finally`, leaves it as it was.
int jsonDepth = 0;

/// [jsonDepth] plus one, the level of an object or a list entered from
/// [depth], or a [JsonErrorCode.tooDeep] past [Json.maxDepth].
int enterJsonLevel(int depth) {
  if (depth < Json.maxDepth) return depth + 1;
  throw JsonException(
    code: JsonErrorCode.tooDeep,
    message:
        'the objects and the lists nest more than ${Json.maxDepth} levels '
        'deep (Json.maxDepth), as a cycle of objects does when written',
  );
}

/// [error], caught while a value was read or written, as a
/// [JsonException]: anything else becomes a [JsonErrorCode.invalidValue]
/// that keeps it as its cause. A stack overflow or a lack of memory is
/// thrown again as it is, with its [stack], since nothing at the place of
/// the value explains it.
JsonException jsonFaultOf({required Object error, required StackTrace stack}) {
  if (error is StackOverflowError || error is OutOfMemoryError) {
    Error.throwWithStackTrace(error, stack);
  }
  return error is JsonException ? error : JsonException.invalid(error);
}

/// Throws [error], caught while a value was read or written, with the
/// place of the value: the fault of [jsonFaultOf] goes through [inside].
///
/// It is called in the `catch` rather than wrapping the decoding in a
/// function, so that a deep JSON does not spend more of the stack.
Never throwInside({
  required Object error,
  required StackTrace stack,
  required JsonException Function(JsonException error) inside,
}) => Error.throwWithStackTrace(inside(jsonFaultOf(error: error, stack: stack)), stack);

/// [json] as an object of JSON: a map whose keys are all texts, such as
/// the `Map<Object?, Object?>` a platform channel gives.
Map<String, Object?> jsonObjectOf(Object? json) => switch (json) {
  Map<String, Object?>() => json,
  Map() when json.keys.every((key) => key is String) => json.cast<String, Object?>(),
  _ => throw JsonException.wrongType(expected: 'an object', found: json),
};
