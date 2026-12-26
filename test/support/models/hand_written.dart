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

/// Classes written by hand, without `@Json`, that the models of the tests
/// hold: each one follows the contract of a nested class another way.
library;

import 'package:meta/meta.dart';

/// A `fromJson` factory and a `toJson` on `Map<String, dynamic>`, as
/// older code writes them.
@immutable
final class Money {
  final int cents;
  final String currency;

  const Money({required this.cents, required this.currency});

  factory Money.fromJson(Map<String, dynamic> json) =>
      Money(cents: json['cents'] as int, currency: json['currency'] as String);

  @override
  int get hashCode => Object.hash(cents, currency);

  @override
  bool operator ==(Object other) => other is Money && other.cents == cents && other.currency == currency;

  Map<String, dynamic> toJson() => <String, dynamic>{'cents': cents, 'currency': currency};
}

/// A static `fromJson` instead of a factory.
@immutable
final class Point {
  final int x;
  final int y;

  const Point({required this.x, required this.y});

  @override
  int get hashCode => Object.hash(x, y);

  @override
  bool operator ==(Object other) => other is Point && other.x == x && other.y == y;

  static Point fromJson(Map<String, Object?> json) => _pointOf(json);

  Map<String, Object?> toJson() => <String, Object?>{'x': x, 'y': y};
}

/// A generative constructor `.fromJson`, and a `toJson` with an optional
/// parameter.
@immutable
final class Label {
  final String text;

  const Label(this.text);

  Label.fromJson(Map<String, Object?> json) : text = json['text']! as String;

  @override
  int get hashCode => text.hashCode;

  @override
  bool operator ==(Object other) => other is Label && other.text == text;

  Map<String, Object?> toJson({bool isUpper = false}) => <String, Object?>{'text': isUpper ? text.toUpperCase() : text};
}

/// A sealed class that picks its subclass from the key `kind` by hand.
sealed class Figure {
  const Figure();

  factory Figure.fromJson(Map<String, Object?> json) => switch (json['kind']) {
    'square' => Square(json['side']! as int),
    'disc' => Disc(json['radius']! as int),
    _ => throw FormatException('unknown figure ${json['kind']}'),
  };

  Map<String, Object?> toJson();
}

@immutable
final class Square extends Figure {
  final int side;

  const Square(this.side);

  @override
  int get hashCode => side.hashCode;

  @override
  bool operator ==(Object other) => other is Square && other.side == side;

  @override
  Map<String, Object?> toJson() => <String, Object?>{'kind': 'square', 'side': side};
}

@immutable
final class Disc extends Figure {
  final int radius;

  const Disc(this.radius);

  @override
  int get hashCode => radius.hashCode;

  @override
  bool operator ==(Object other) => other is Disc && other.radius == radius;

  @override
  Map<String, Object?> toJson() => <String, Object?>{'kind': 'disc', 'radius': radius};
}

/// An extension type over the object it reads.
extension type const Ref(Map<String, Object?> json) {
  factory Ref.fromJson(Map<String, Object?> json) => Ref(json);

  Map<String, Object?> toJson() => json;
}

/// A mixin class, read by its static `fromJson`.
mixin class Audit {
  /// The audit of the system, which every JSON of an audit reads as.
  static final Audit system = Audit();

  String get by => 'system';

  static Audit fromJson(Map<String, Object?> json) => system;

  Map<String, Object?> toJson() => <String, Object?>{'by': by};
}

/// An enum with fields and its own `toJson`: the builder writes it by its
/// name all the same.
enum Unit {
  kilogram('kg'),
  litre('l');

  final String symbol;

  const Unit(this.symbol);

  Object toJson() => symbol;
}

/// A class that only writes itself.
final class Snapshot {
  final int count;

  const Snapshot(this.count);

  Map<String, Object?> toJson() => <String, Object?>{'count': count};
}

/// A class that only reads itself.
final class Command {
  final String name;

  const Command(this.name);

  factory Command.fromJson(Map<String, Object?> json) => Command(json['name']! as String);
}

/// A class whose hand-written `fromJson` casts, and throws a `TypeError`
/// on a value of another type.
final class Strict {
  final int value;

  const Strict(this.value);

  factory Strict.fromJson(Map<String, Object?> json) => Strict(json['value']! as int);

  Map<String, Object?> toJson() => <String, Object?>{'value': value};
}

/// The [Point] of [json], read outside the class so that its static
/// `fromJson`, the case under test, stays a static method.
Point _pointOf(Map<String, Object?> json) => Point(x: json['x']! as int, y: json['y']! as int);
