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

part '../../gen/json/support/models/line.g.dart';

enum LineState { pending, shipped, cancelled }

/// The model the benchmark reads and writes, with the usual kinds of
/// fields.
@Json(rename: JsonRename.snake)
final class Line {
  final String id;
  final int quantity;
  final double price;
  final DateTime createdAt;
  final LineState state;
  final List<String> tags;
  final String? note;

  const Line({
    required this.id,
    required this.quantity,
    required this.price,
    required this.createdAt,
    this.state = LineState.pending,
    this.tags = const [],
    this.note,
  });

  factory Line.fromJson(Map<String, Object?> json) => _$LineFromJson(json);

  Map<String, Object?> toJson() => _$LineToJson(this);
}

/// The same model with its fromJson and toJson written by hand, as one
/// would without the builder: casts, and no path in the errors.
final class HandLine {
  final String id;
  final int quantity;
  final double price;
  final DateTime createdAt;
  final LineState state;
  final List<String> tags;
  final String? note;

  const HandLine({
    required this.id,
    required this.quantity,
    required this.price,
    required this.createdAt,
    required this.state,
    required this.tags,
    required this.note,
  });

  factory HandLine.fromJson(Map<String, Object?> json) => HandLine(
    id: json['id']! as String,
    quantity: json['quantity']! as int,
    price: (json['price']! as num).toDouble(),
    createdAt: DateTime.parse(json['created_at']! as String),
    state: LineState.values.byName(json['state']! as String),
    tags: List<String>.unmodifiable(json['tags']! as List<Object?>),
    note: json['note'] as String?,
  );

  Map<String, Object?> toJson() => <String, Object?>{
    'id': id,
    'quantity': quantity,
    'price': price,
    'created_at': createdAt.toIso8601String(),
    'state': state.name,
    'tags': tags,
    'note': note,
  };
}
