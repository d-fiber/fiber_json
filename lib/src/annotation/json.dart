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

import 'package:meta/meta_meta.dart';

/// How the names of the fields become the keys of the JSON, unless a field
/// gives its own with `@JsonName`.
enum JsonRename {
  /// `dueAt` stays `dueAt`.
  none,

  /// `dueAt` becomes `due_at`.
  snake,

  /// `dueAt` becomes `DUE_AT`.
  screamingSnake,

  /// `dueAt` becomes `due-at`.
  kebab,

  /// `dueAt` becomes `DueAt`.
  pascal,
}

/// A model that reads and writes itself as JSON: the builder writes its
/// `_$<Model>FromJson` and `_$<Model>ToJson` in the part of its file,
/// under `lib/gen/json/` in the same tree: `lib/src/task.dart` has the part
/// `lib/gen/json/src/task.g.dart`.
///
/// The model declares the part, then the factory and the method that call
/// what the builder writes:
///
/// ```dart
/// part '../gen/json/src/task.g.dart';
///
/// @Json(rename: JsonRename.snake)
/// final class Task {
///   final String id;
///   final DateTime? dueAt; // "due_at" in the JSON
///
///   final List<Tag> tags;
///
///   const Task({required this.id, this.dueAt, this.tags = const []});
///
///   factory Task.fromJson(Object? json) => _$TaskFromJson(json);
///
///   Map<String, Object?> toJson() => _$TaskToJson(this);
/// }
/// ```
///
/// `fromJson` calls the unnamed constructor with the keys of the JSON; a
/// key missing for a parameter with a default takes the default, and one
/// missing for a nullable field gives `null`. A JSON that does not fit
/// throws a `JsonException` that names the key at fault. `toJson` writes
/// every public field, those of the superclasses too, except the
/// `@JsonIgnore` ones.
@Target(<TargetKind>{TargetKind.classType})
final class Json {
  /// How deeply the objects and the lists of a JSON may nest, read or
  /// written: 512 unless the app changes it.
  ///
  /// `fromJson` and `toJson` throw a `JsonException` of the code `tooDeep`
  /// past it, rather than run out of stack: a payload crafted to nest a
  /// million lists, or a cycle of objects such as a node that holds its
  /// parent, fails with its path like any other fault. The outermost object
  /// counts as one level, each object or list inside it as one more, so a
  /// tree whose nodes keep their children in a list spends two levels per
  /// node.
  ///
  /// 512 leaves room for any JSON a person or a server writes, and stays
  /// well inside the stack of an isolate or of a browser. Raise it once, at
  /// the start of the app, for models that nest deeper:
  ///
  /// ```dart
  /// void main() {
  ///   Json.maxDepth = 2000;
  ///   runApp(const App());
  /// }
  /// ```
  static int maxDepth = 512;

  /// How the names of the fields become keys.
  final JsonRename rename;

  /// Whether `toJson` writes the keys of the fields that are `null`.
  final bool isNullIncluded;

  /// Whether the builder writes `_$<Model>FromJson`.
  final bool isDecoding;

  /// Whether the builder writes `_$<Model>ToJson`.
  final bool isEncoding;

  /// The annotation of a model.
  const Json({
    this.rename = JsonRename.none,
    this.isNullIncluded = true,
    this.isDecoding = true,
    this.isEncoding = true,
  });
}

/// The key of a field in the JSON, when it differs from what the model
/// renames it to.
///
/// ```dart
/// @JsonName('_id')
/// final String id;
/// ```
@Target(<TargetKind>{TargetKind.field})
final class JsonName {
  /// The key.
  final String name;

  /// The key [name].
  const JsonName(this.name);
}

/// A field that the JSON neither reads nor writes, such as a value the app
/// computes. When the constructor takes it, it has a default.
///
/// ```dart
/// @JsonIgnore()
/// final bool isSelected;
/// ```
@Target(<TargetKind>{TargetKind.field})
final class JsonIgnore {
  /// The annotation of an ignored field.
  const JsonIgnore();
}

/// How a value of an enum is written, when it is not its name.
///
/// ```dart
/// enum Status {
///   @JsonValue('in_progress')
///   inProgress,
///   @JsonValue(2)
///   done,
/// }
/// ```
@Target(<TargetKind>{TargetKind.enumValue})
final class JsonValue {
  /// The text or the number that writes the value.
  final Object value;

  /// The value written [value], a `String` or an `int`.
  const JsonValue(this.value);
}

/// The value that a text or a number naming no value of an enum reads as,
/// instead of a `JsonException`: a value a newer server added, say.
///
/// On a value of the enum, it applies wherever the enum is read:
///
/// ```dart
/// enum Status {
///   todo,
///   done,
///   @JsonFallback()
///   unknown,
/// }
/// ```
///
/// On a field, with the value, it applies to that field alone, the items
/// of its lists, sets and maps included, and wins over the one of the
/// enum:
///
/// ```dart
/// @JsonFallback(Status.todo)
/// final List<Status> history;
/// ```
///
/// A value of another type, such as `true` or `null`, is still refused,
/// and so is an unknown key of a map, which would otherwise collide with
/// another key.
@Target(<TargetKind>{TargetKind.enumValue, TargetKind.field})
final class JsonFallback {
  /// The value an unknown one reads as, given on a field only.
  final Enum? value;

  /// On a value of an enum, without [value]; on a field, with the [value]
  /// of the enum it reads.
  const JsonFallback([this.value]);
}

/// A sealed class whose subclasses are written as one object, with a [key]
/// that says which: `{"type": "circle", "radius": 2}`.
///
/// Each subclass is a `@Json()` model, tagged with its name renamed by
/// [rename], or with its `@JsonTag`. The sealed class declares the
/// `fromJson` that picks the subclass, and the `toJson` that writes the
/// tag first:
///
/// ```dart
/// @JsonUnion(key: 'type', fallback: UnknownShape)
/// sealed class Shape {
///   const Shape();
///
///   factory Shape.fromJson(Object? json) => _$ShapeFromJson(json);
///
///   Map<String, Object?> toJson() => _$ShapeToJson(this);
/// }
///
/// @Json()
/// @JsonTag('circle')
/// final class Circle extends Shape {
///   final double radius;
///
///   const Circle({required this.radius});
/// }
///
/// @Json()
/// final class UnknownShape extends Shape {
///   final String type; // keeps the tag it was read with
///
///   const UnknownShape({required this.type});
/// }
/// ```
///
/// A tag that names no subclass is a `JsonException` of the code
/// `unknownValue` that lists the known ones, unless there is a [fallback],
/// which it then reads as. A missing tag, or one that is not a text, is
/// refused either way.
@Target(<TargetKind>{TargetKind.classType})
final class JsonUnion {
  /// The key of the tag in the object.
  final String key;

  /// How the names of the subclasses become tags, unless one has a
  /// `@JsonTag`.
  final JsonRename rename;

  /// The subclass that an unknown tag reads as, or null. It may hold a
  /// `String` field at [key], which then keeps the tag it was read with and
  /// writes it back.
  final Type? fallback;

  /// The annotation of a sealed class whose subclasses are told apart by
  /// [key].
  const JsonUnion({this.key = 'type', this.rename = JsonRename.none, this.fallback});
}

/// The tag of a subclass of a `@JsonUnion`, when it is not the name of the
/// class renamed by the union.
///
/// ```dart
/// @Json()
/// @JsonTag('circle')
/// final class Circle extends Shape { ... }
/// ```
@Target(<TargetKind>{TargetKind.classType})
final class JsonTag {
  /// The tag.
  final String tag;

  /// The tag [tag].
  const JsonTag(this.tag);
}
