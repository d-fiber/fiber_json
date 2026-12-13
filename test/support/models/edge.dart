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

import 'package:fiber_json/fiber_json.dart';

part '../../gen/json/support/models/edge.g.dart';

class Entity {
  final String id;
  final num weight;

  const Entity({required this.id, required this.weight});
}

mixin Stamped {
  DateTime? stampedAt;
}

/// A model that holds the fields a model rarely has: an inherited one, one
/// declared again with a narrower type, one of a mixin, names that look
/// like the generated code, keys with dots and brackets.
@Json(rename: JsonRename.snake)
final class Parcel extends Entity with Stamped {
  static int instances = 0;
  @override
  // ignore: overridden_fields, the case under test.
  final int weight;
  final int json;
  final String value;
  final int a$b;
  final String required;
  @JsonName('size.cm')
  final int sizeCm;
  @JsonName('[0]')
  final int first;
  @JsonName('é ü 😀\n')
  final String unicode;
  @JsonIgnore()
  final bool selected;
  final String? note;
  final Age? age;
  late final String summary = '$id:$weight';
  late String code;
  int count = 3;
  String? comment = 'none';

  Parcel(
    this.json, {
    required super.id,
    required this.weight,
    this.value = 'v',
    this.a$b = 0,
    this.required = 'yes',
    this.sizeCm = 0,
    this.first = 0,
    this.unicode = '',
    this.selected = false,
    this.note = 'default',
    this.age,
  }) : super(weight: weight);

  factory Parcel.fromJson(Map<String, Object?> json) => _$ParcelFromJson(json);

  String get display => id;

  Map<String, Object?> toJson() => _$ParcelToJson(this);
}

/// A model whose constructor asserts what it accepts.
@Json()
final class Age {
  final int years;

  const Age(this.years) : assert(years >= 0, 'an age is never negative');

  factory Age.fromJson(Map<String, Object?> json) => _$AgeFromJson(json);

  Map<String, Object?> toJson() => _$AgeToJson(this);
}

/// A model with positional parameters, one optional.
@Json()
final class Pair {
  final int left;
  final int right;
  final int? extra;

  const Pair(this.left, [this.right = 0, this.extra]);

  factory Pair.fromJson(Map<String, Object?> json) => _$PairFromJson(json);

  Map<String, Object?> toJson() => _$PairToJson(this);
}

/// A model that leaves out its null keys, of any kind.
@Json(isNullIncluded: false)
final class Sparse {
  final dynamic loose;
  final Object? other;
  final List<int?>? values;
  final Sparse? child;
  final Map<int, String> pages;

  const Sparse({this.loose, this.other, this.values, this.child, this.pages = const {}});

  factory Sparse.fromJson(Map<String, Object?> json) => _$SparseFromJson(json);

  Map<String, Object?> toJson() => _$SparseToJson(this);
}
