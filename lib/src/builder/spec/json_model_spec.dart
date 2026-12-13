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

import 'package:fiber_json/src/builder/spec/json_type_code.dart';

/// How the constructor of a model receives a field.
enum JsonArgument {
  /// A named parameter: `title: ...`.
  named,

  /// A positional parameter, in its place.
  positional,

  /// No parameter: a `late` field without a value is set after the
  /// constructor, and its key is needed.
  assigned,

  /// No parameter: a field that is not final is set after the constructor
  /// when the JSON has its key, and keeps its own value otherwise.
  assignedIfPresent,

  /// No parameter, and the field is final: `toJson` writes it, `fromJson`
  /// does not read it.
  writtenOnly,
}

/// A field of a model, as the builder writes it.
final class JsonFieldSpec {
  /// The name of the field in Dart: `dueAt`.
  final String name;

  /// Its key in the JSON: `due_at`.
  final String key;

  /// Its `JsonType`.
  final JsonTypeCode type;

  /// How the constructor receives it.
  final JsonArgument argument;

  /// The default of its parameter, given when its key is missing or `null`.
  final String? defaultCode;

  /// Whether it may be `null`.
  final bool isNullable;

  /// The place of its positional parameter, from 0, or null.
  final int? position;

  /// The field [name] written at [key] with [type].
  const JsonFieldSpec({
    required this.name,
    required this.key,
    required this.type,
    required this.argument,
    required this.defaultCode,
    required this.isNullable,
    this.position,
  });
}

/// A `@Json` model, as the builder writes it.
final class JsonModelSpec {
  /// The name of the class: `Task`.
  final String name;

  /// Its fields, those of its superclasses first, the positional parameters
  /// in their order.
  final List<JsonFieldSpec> fields;

  /// Whether `_$<Model>FromJson` is written.
  final bool isWritingFromJson;

  /// Whether `_$<Model>ToJson` is written.
  final bool isWritingToJson;

  /// Whether `toJson` writes the keys of the fields that are `null`.
  final bool isNullIncluded;

  /// The prefix of the names of `fiber_json` in the library: `json.` or
  /// empty.
  final String prefix;

  /// The key of the tag that `toJson` writes first, for a case of a
  /// `@JsonUnion`: `type`. Null otherwise, and for the fallback that keeps
  /// its tag in a field, which then comes first in [fields].
  final String? tagKey;

  /// The tag written at [tagKey]: `circle`.
  final String? tag;

  /// The model [name] with its [fields].
  const JsonModelSpec({
    required this.name,
    required this.prefix,
    required this.fields,
    required this.isWritingFromJson,
    required this.isWritingToJson,
    required this.isNullIncluded,
    this.tagKey,
    this.tag,
  });
}

/// A case of a `@JsonUnion`: a `@Json` subclass and its tag.
final class JsonUnionCase {
  /// The name of the subclass: `Circle`.
  final String name;

  /// Its tag: `circle`.
  final String tag;

  /// The case [name], tagged [tag].
  const JsonUnionCase({required this.name, required this.tag});
}

/// A sealed class annotated with `@JsonUnion`, as the builder writes it.
final class JsonUnionSpec {
  /// The name of the sealed class: `Shape`.
  final String name;

  /// The prefix of the names of `fiber_json` in the library: `json.` or
  /// empty.
  final String prefix;

  /// The key of the tag: `type`.
  final String key;

  /// The subclasses, in the order of the library.
  final List<JsonUnionCase> cases;

  /// The name of the subclass an unknown tag reads as, or null.
  final String? fallback;

  /// The union [name], whose [cases] are told apart by [key].
  const JsonUnionSpec({
    required this.name,
    required this.prefix,
    required this.key,
    required this.cases,
    required this.fallback,
  });
}
