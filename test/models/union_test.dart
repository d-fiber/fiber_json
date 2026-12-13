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

import 'dart:convert';

import 'package:fiber_json/fiber_json.dart';
import 'package:test/test.dart';

import '../support/models/event.dart';

Matcher _fault({required JsonErrorCode code, required String where, String message = ''}) => throwsA(
  isA<JsonException>()
      .having((error) => error.code, 'code', code)
      .having((error) => error.where, 'where', where)
      .having((error) => error.message, 'message', contains(message)),
);

void main() {
  group('a union', () {
    test('reads the case its tag names', () {
      // Act
      final click = Event.fromJson(<String, Object?>{'kind': 'click', 'x': 1, 'y': 2});
      final key = Event.fromJson(<String, Object?>{'kind': 'key_press', 'key': 'a', 'with_shift': true});

      // Assert
      expect(click, isA<Click>().having((click) => click.y, 'y', 2));
      expect(key, isA<KeyPress>().having((key) => key.withShift, 'shift', true));
    });

    test('tags a case with its @JsonTag, or its name renamed by the union', () {
      // Act
      final click = const Click(x: 1, y: 2).toJson();
      final key = const KeyPress(key: 'a').toJson();
      final card = const Card('4242').toJson();

      // Assert
      expect(click['kind'], 'click');
      expect(key['kind'], 'key_press');
      expect(card['type'], 'Card');
    });

    test('writes the tag first, from the union or from the case', () {
      // Arrange
      const Event event = KeyPress(key: 'a');

      // Act
      final fromUnion = event.toJson();
      final fromCase = const Card('4242').toJson();

      // Assert
      expect(fromUnion.keys.toList(), <String>['kind', 'key', 'with_shift']);
      expect(fromCase.keys.toList(), <String>['type', 'last4']);
    });

    test('reads back what it writes', () {
      // Arrange
      const events = <Event>[Click(x: 3, y: 4), KeyPress(key: 'z', withShift: true), UnknownEvent(kind: 'scroll')];

      // Act
      final read = <Event>[for (final event in events) Event.fromJson(jsonDecode(jsonEncode(event.toJson())))];

      // Assert
      expect(
        <Object?>[for (final event in read) event.toJson()],
        <Object?>[for (final event in events) event.toJson()],
      );
      expect(read.map((event) => event.runtimeType), <Type>[Click, KeyPress, UnknownEvent]);
    });

    test('reads an unknown tag as the fallback, which keeps it', () {
      // Act
      final event = Event.fromJson(<String, Object?>{'kind': 'scroll', 'delta': 3});

      // Assert
      expect(event, isA<UnknownEvent>());
      expect(event.toJson(), <String, Object?>{'kind': 'scroll'});
    });

    test('without fallback, refuses an unknown tag and lists the known ones', () {
      // Assert
      expect(
        () => Payment.fromJson(<String, Object?>{'type': 'Cheque'}),
        _fault(code: JsonErrorCode.unknownValue, where: 'type', message: 'expected one of Card, Cash, found "Cheque"'),
      );
    });

    test('refuses a missing tag or one that is not a text, fallback or not', () {
      // Assert
      expect(() => Event.fromJson(<String, Object?>{'x': 1}), _fault(code: JsonErrorCode.missingKey, where: 'kind'));
      expect(() => Event.fromJson(<String, Object?>{'kind': 3}), _fault(code: JsonErrorCode.wrongType, where: 'kind'));
      expect(
        () => Payment.fromJson(<String, Object?>{'type': null}),
        _fault(code: JsonErrorCode.wrongType, where: 'type'),
      );
    });

    test('names the key at fault inside the case', () {
      // Assert
      expect(
        () => Event.fromJson(<String, Object?>{'kind': 'click', 'x': 'left'}),
        _fault(code: JsonErrorCode.wrongType, where: 'x'),
      );
    });

    test('refuses a root that is not an object', () {
      // Assert
      expect(() => Event.fromJson(jsonDecode('["click"]')), _fault(code: JsonErrorCode.wrongType, where: r'$'));
    });

    test('a case still reads alone, without its tag', () {
      // Act
      final card = Card.fromJson(<String, Object?>{'last4': '4242'});

      // Assert
      expect(card.last4, '4242');
    });
  });

  group('a union inside a model', () {
    final json = <String, Object?>{
      'events': <Object?>[
        <String, Object?>{'kind': 'click', 'x': 1, 'y': 2},
        <String, Object?>{'kind': 'key_press', 'key': 'a', 'with_shift': false},
      ],
      'payments': <String, Object?>{
        'first': <String, Object?>{'type': 'Card', 'last4': '1111'},
        'second': <String, Object?>{'type': 'Cash'},
      },
      'main': <String, Object?>{'type': 'Cash'},
    };

    test('reads and writes it in a field, a list and a map', () {
      // Act
      final timeline = Timeline.fromJson(json);

      // Assert
      expect(timeline.events.last, isA<KeyPress>());
      expect(timeline.payments['first'], isA<Card>());
      expect(timeline.main, isA<Cash>());
      expect(timeline.toJson(), json);
    });

    test('names the path of an unknown tag', () {
      // Assert
      expect(
        () => Timeline.fromJson(<String, Object?>{
          ...json,
          'payments': <String, Object?>{
            'first': <String, Object?>{'type': 'Gold'},
          },
        }),
        _fault(code: JsonErrorCode.unknownValue, where: 'payments.first.type'),
      );
      expect(
        () => Timeline.fromJson(<String, Object?>{
          'events': <Object?>[
            <String, Object?>{'kind': 'click', 'x': 1},
          ],
        }),
        _fault(code: JsonErrorCode.missingKey, where: 'events[0].y'),
      );
    });
  });
}
