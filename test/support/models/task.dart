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

import 'tag.dart';

part '../../gen/json/support/models/task.g.dart';

enum Status {
  todo,
  @JsonValue('in_progress')
  inProgress,
  @JsonValue(9)
  done,
}

enum Color { red, blue }

@Json(rename: JsonRename.snake)
final class Task {
  final String id;
  final String title;
  final DateTime? dueAt;
  final List<Tag> tags;
  final Status status;
  final Map<String, int> countsByDay;
  final Map<Color, double> weights;
  final Map<int, String> pages;
  final Set<String> labels;
  final Duration? estimate;
  final Uri? link;
  final BigInt? bigNumber;
  final Object? extra;
  final num score;
  @JsonName('_v')
  final int version;
  @JsonIgnore()
  final bool isSelected;

  String? note;

  Task({
    required this.id,
    required this.title,
    this.dueAt,
    this.tags = const [],
    this.status = Status.todo,
    this.countsByDay = const {},
    this.weights = const {},
    this.pages = const {},
    this.labels = const {},
    this.estimate,
    this.link,
    this.bigNumber,
    this.extra,
    this.score = 0,
    this.version = 1,
    this.isSelected = false,
  });

  factory Task.fromJson(Object? json) => _$TaskFromJson(json);

  Map<String, Object?> toJson() => _$TaskToJson(this);
}
