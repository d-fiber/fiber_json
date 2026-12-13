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

import 'hand_written.dart' as hw;

part '../../gen/json/support/models/order.g.dart';

/// A model whose fields are classes written by hand, imported with a
/// prefix, in every shape a field takes.
@Json()
final class Order {
  final hw.Money total;
  final hw.Money? tip;
  final List<hw.Money> lines;
  final List<hw.Money?> maybeLines;
  final Set<hw.Point> points;
  final Map<String, hw.Money> byName;
  final Map<hw.Unit, hw.Money> byUnit;
  final List<List<hw.Money>> grid;
  final Map<String, List<hw.Money?>>? groups;
  final hw.Label label;
  final hw.Figure figure;
  final hw.Ref ref;
  final hw.Audit audit;
  final hw.Unit unit;
  final hw.Strict strict;
  final _Note note;

  const Order({
    required this.total,
    this.tip,
    this.lines = const [],
    this.maybeLines = const [],
    this.points = const {},
    this.byName = const {},
    this.byUnit = const {},
    this.grid = const [],
    this.groups,
    this.label = const hw.Label('none'),
    this.figure = const hw.Square(1),
    this.ref = const hw.Ref(<String, Object?>{}),
    required this.audit,
    this.unit = hw.Unit.kilogram,
    this.strict = const hw.Strict(0),
    this.note = const _Note(''),
  });

  factory Order.fromJson(Map<String, Object?> json) => _$OrderFromJson(json);

  Map<String, Object?> toJson() => _$OrderToJson(this);
}

/// A model that is only written, so its nested class needs no `fromJson`.
@Json(isDecoding: false)
final class Report {
  final hw.Snapshot snapshot;
  final List<hw.Snapshot> history;

  const Report({required this.snapshot, this.history = const []});

  Map<String, Object?> toJson() => _$ReportToJson(this);
}

/// A model that is only read, so its nested class needs no `toJson`.
@Json(isEncoding: false)
final class Request {
  final hw.Command command;

  const Request({required this.command});

  factory Request.fromJson(Map<String, Object?> json) => _$RequestFromJson(json);
}

final class _Note {
  final String text;

  const _Note(this.text);

  factory _Note.fromJson(Map<String, Object?> json) => _Note(json['text']! as String);

  Map<String, Object?> toJson() => <String, Object?>{'text': text};
}
