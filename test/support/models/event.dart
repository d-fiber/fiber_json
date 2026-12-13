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

part '../../gen/json/support/models/event.g.dart';

/// A union with a renamed tag, a tag of its own and a fallback that keeps
/// the tag it was read with.
@JsonUnion(key: 'kind', rename: JsonRename.snake, fallback: UnknownEvent)
sealed class Event {
  const Event();

  factory Event.fromJson(Object? json) => _$EventFromJson(json);

  Map<String, Object?> toJson() => _$EventToJson(this);
}

@Json()
@JsonTag('click')
final class Click extends Event {
  final int x;
  final int y;

  const Click({required this.x, required this.y});
}

@Json(rename: JsonRename.snake)
final class KeyPress extends Event {
  final String key;
  final bool withShift;

  const KeyPress({required this.key, this.withShift = false});
}

@Json()
final class UnknownEvent extends Event {
  final String kind;

  const UnknownEvent({required this.kind});
}

/// A union without fallback, with the default key and tags.
@JsonUnion()
sealed class Payment {
  const Payment();

  factory Payment.fromJson(Object? json) => _$PaymentFromJson(json);

  Map<String, Object?> toJson();
}

@Json()
final class Card extends Payment {
  final String last4;

  const Card(this.last4);

  factory Card.fromJson(Object? json) => _$CardFromJson(json);

  @override
  Map<String, Object?> toJson() => _$CardToJson(this);
}

@Json()
final class Cash extends Payment {
  const Cash();

  @override
  Map<String, Object?> toJson() => _$CashToJson(this);
}

/// A model that holds unions in a field, a list and a map.
@Json()
final class Timeline {
  final List<Event> events;
  final Map<String, Payment> payments;
  final Payment? main;

  const Timeline({this.events = const [], this.payments = const {}, this.main});

  factory Timeline.fromJson(Object? json) => _$TimelineFromJson(json);

  Map<String, Object?> toJson() => _$TimelineToJson(this);
}
