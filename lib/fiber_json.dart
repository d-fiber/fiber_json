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

/// Models that read and write themselves as JSON.
///
/// Annotate a class with `@Json()`, declare its part, and the builder
/// writes the code that reads it from what `jsonDecode` gives and writes it
/// to what `jsonEncode` takes. The part lives under `lib/gen/json/`, in the
/// same tree as `lib/`, so the generated code stays apart from the code
/// written by hand:
///
/// ```dart
/// // lib/src/task.dart
/// part '../gen/json/src/task.g.dart';
///
/// @Json()
/// final class Task {
///   final String title;
///   final bool done;
///
///   const Task({required this.title, this.done = false});
///
///   factory Task.fromJson(Object? json) => _$TaskFromJson(json);
///
///   Map<String, Object?> toJson() => _$TaskToJson(this);
/// }
///
/// final task = Task.fromJson(jsonDecode(body));
/// ```
///
/// A JSON that does not fit throws a `JsonException` that names the key at
/// fault, such as `tasks[2].due_at`.
library;

export 'package:fiber_json/src/annotation/json.dart';
export 'package:fiber_json/src/runtime/json_collections.dart';
export 'package:fiber_json/src/runtime/json_enum.dart';
export 'package:fiber_json/src/runtime/json_exception.dart';
export 'package:fiber_json/src/runtime/json_model.dart';
export 'package:fiber_json/src/runtime/json_type.dart';
export 'package:fiber_json/src/runtime/json_values.dart';
