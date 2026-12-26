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

import '../support/models/hand_written.dart';
import '../support/models/order.dart';

Matcher _fault({required JsonErrorCode code, required String where, Matcher message = anything}) => throwsA(
  isA<JsonException>()
      .having((error) => error.code, 'code', code)
      .having((error) => error.where, 'where', where)
      .having((error) => error.message, 'message', message),
);

void main() {
  final full = <String, Object?>{
    'total': <String, Object?>{'cents': 1250, 'currency': 'EUR'},
    'tip': null,
    'lines': <Object?>[
      <String, Object?>{'cents': 1000, 'currency': 'EUR'},
      <String, Object?>{'cents': 250, 'currency': 'EUR'},
    ],
    'maybeLines': <Object?>[
      null,
      <String, Object?>{'cents': 1, 'currency': 'USD'},
    ],
    'points': <Object?>[
      <String, Object?>{'x': 1, 'y': 2},
    ],
    'byName': <String, Object?>{
      'food': <String, Object?>{'cents': 900, 'currency': 'EUR'},
    },
    'byUnit': <String, Object?>{
      'litre': <String, Object?>{'cents': 350, 'currency': 'EUR'},
    },
    'grid': <Object?>[
      <Object?>[
        <String, Object?>{'cents': 5, 'currency': 'EUR'},
      ],
      <Object?>[],
    ],
    'groups': <String, Object?>{
      'a': <Object?>[
        null,
        <String, Object?>{'cents': 7, 'currency': 'EUR'},
      ],
    },
    'label': <String, Object?>{'text': 'gift'},
    'figure': <String, Object?>{'kind': 'disc', 'radius': 3},
    'ref': <String, Object?>{'any': 'thing'},
    'audit': <String, Object?>{'by': 'system'},
    'unit': 'litre',
    'strict': <String, Object?>{'value': 4},
    'note': <String, Object?>{'text': 'thanks'},
  };

  group('a class without @Json, with fromJson and toJson by hand', () {
    test('is read in every shape a field takes', () {
      // Act
      final order = Order.fromJson(full);

      // Assert
      expect(order.total, const Money(cents: 1250, currency: 'EUR'));
      expect(order.tip, isNull);
      expect(order.lines.last, const Money(cents: 250, currency: 'EUR'));
      expect(order.maybeLines, <Money?>[null, const Money(cents: 1, currency: 'USD')]);
      expect(order.points, <Point>{const Point(x: 1, y: 2)});
      expect(order.byName['food']!.cents, 900);
      expect(order.byUnit[Unit.litre]!.cents, 350);
      expect(order.grid.first.single.cents, 5);
      expect(order.grid.last, isEmpty);
      expect(order.groups!['a'], <Money?>[null, const Money(cents: 7, currency: 'EUR')]);
      expect(order.label, const Label('gift'));
      expect(order.figure, const Disc(3));
      expect(order.ref.json, <String, Object?>{'any': 'thing'});
      expect(order.audit.by, 'system');
      expect(order.unit, Unit.litre);
      expect(order.strict.value, 4);
      expect(order.note.text, 'thanks');
    });

    test('is written by its own toJson, and jsonEncode takes it', () {
      // Act
      final written = jsonDecode(jsonEncode(Order.fromJson(full)));

      // Assert
      expect(written, full);
    });

    test('toJson gives maps, never the objects, to jsonEncode', () {
      // Act
      final json = Order.fromJson(full).toJson();

      // Assert
      expect(json['total'], isA<Map<String, Object?>>());
      expect((json['lines']! as List<Object?>).first, isA<Map<String, Object?>>());
      expect(json['points'], isA<List<Object?>>());
    });

    test('an enum with its own toJson is still written by its name', () {
      // Act
      final json = Order.fromJson(full).toJson();

      // Assert
      expect(json['unit'], 'litre');
      expect((json['byUnit']! as Map<String, Object?>).keys, <String>['litre']);
    });

    test('a toJson with an optional parameter is called without it', () {
      // Act
      final json = Order.fromJson(full).toJson();

      // Assert
      expect(json['label'], <String, Object?>{'text': 'gift'});
    });

    test('a fault inside a nested object keeps its path', () {
      // Assert
      expect(
        () => Order.fromJson(<String, Object?>{
          ...full,
          'groups': <String, Object?>{
            'a': <Object?>[null, 'seven'],
          },
        }),
        _fault(code: JsonErrorCode.wrongType, where: 'groups.a[1]'),
      );
      expect(
        () => Order.fromJson(<String, Object?>{
          ...full,
          'grid': <Object?>[
            <Object?>[],
            <Object?>[<Object?>[]],
          ],
        }),
        _fault(
          code: JsonErrorCode.wrongType,
          where: 'grid[1][0]',
          message: contains('expected an object, found a list'),
        ),
      );
    });

    test('a cast that fails in a hand-written fromJson names its key', () {
      // Assert
      expect(
        () => Order.fromJson(<String, Object?>{
          ...full,
          'strict': <String, Object?>{'value': 'four'},
        }),
        _fault(code: JsonErrorCode.invalidValue, where: 'strict', message: contains('String')),
      );
      expect(
        () => Order.fromJson(<String, Object?>{
          ...full,
          'figure': <String, Object?>{'kind': 'cube'},
        }),
        throwsA(
          isA<JsonException>()
              .having((error) => error.where, 'where', 'figure')
              .having((error) => error.cause, 'cause', isA<FormatException>()),
        ),
      );
    });

    test('a sealed class picks its subclass, written back with its kind', () {
      // Act
      final order = Order.fromJson(<String, Object?>{
        ...full,
        'figure': <String, Object?>{'kind': 'square', 'side': 2},
      });

      // Assert
      expect(order.figure, const Square(2));
      expect(order.toJson()['figure'], <String, Object?>{'kind': 'square', 'side': 2});
    });

    test('a set of hand-written classes keeps one of each', () {
      // Act
      final order = Order.fromJson(<String, Object?>{
        ...full,
        'points': <Object?>[
          <String, Object?>{'x': 1, 'y': 2},
          <String, Object?>{'x': 1, 'y': 2},
        ],
      });

      // Assert
      expect(order.points, hasLength(1));
    });
  });

  test('a class with only toJson fits a model with fromJson: false', () {
    // Act
    final json = const Report(snapshot: Snapshot(3), history: <Snapshot>[Snapshot(1)]).toJson();

    // Assert
    expect(json, <String, Object?>{
      'snapshot': <String, Object?>{'count': 3},
      'history': <Object?>[
        <String, Object?>{'count': 1},
      ],
    });
  });

  test('a class with only fromJson fits a model with toJson: false', () {
    // Act
    final request = Request.fromJson(<String, Object?>{
      'command': <String, Object?>{'name': 'sync'},
    });

    // Assert
    expect(request.command.name, 'sync');
  });
}
