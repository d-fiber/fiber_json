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

import 'package:test/test.dart';

import '../support/models/cents.dart';
import '../support/models/edge.dart';
import '../support/models/hand_written.dart';
import '../support/models/order.dart';
import '../support/models/shape.dart';
import '../support/models/tag.dart';
import '../support/models/task.dart';
import '../support/models/tree.dart';

/// The model written by [toJson], sent through `jsonEncode` and `jsonDecode`
/// as a server would, then read by [fromJson].
T _again<T>({
  required Map<String, Object?> Function() toJson,
  required T Function(Map<String, Object?> json) fromJson,
}) => fromJson(jsonDecode(jsonEncode(toJson())) as Map<String, Object?>);

void main() {
  group('fromJson(toJson(x)) gives x back, field by field', () {
    test('Task', () {
      // Arrange
      final task = Task(
        id: 't',
        title: 'Title "quoted" \u{1F600}',
        dueAt: DateTime(2026, 3, 29, 2, 30, 1, 2, 3),
        tags: const <Tag>[
          Tag(name: 'a', price: Cents(5), history: <Cents>[Cents(1)]),
        ],
        status: Status.done,
        countsByDay: const <String, int>{'': 0, 'x': -1},
        weights: const <Color, double>{Color.blue: -0.0},
        pages: const <int, String>{-5: 'minus', 0: 'zero'},
        labels: const <String>{'a', 'b'},
        estimate: const Duration(microseconds: -1),
        link: Uri.parse('https://a.b/c?d=e#f'),
        bigNumber: BigInt.parse('-123456789012345678901234567890'),
        extra: const <Object?>[1, 'x', null, <String, Object?>{}],
        score: 9007199254740992 + 1,
        version: 2,
      )..note = '';

      // Act
      final again = _again(toJson: task.toJson, fromJson: Task.fromJson);

      // Assert
      expect(again.id, task.id);
      expect(again.title, task.title);
      expect(again.dueAt, task.dueAt);
      expect(again.dueAt!.isUtc, isFalse);
      expect(again.tags.single.name, 'a');
      expect(again.tags.single.price, const Cents(5));
      expect(again.tags.single.history, const <Cents>[Cents(1)]);
      expect(again.status, task.status);
      expect(again.countsByDay, task.countsByDay);
      expect(again.weights[Color.blue]!.isNegative, isTrue);
      expect(again.pages, task.pages);
      expect(again.labels, task.labels);
      expect(again.estimate, task.estimate);
      expect(again.link, task.link);
      expect(again.bigNumber, task.bigNumber);
      expect(again.extra, task.extra);
      expect(again.score, 9007199254740992 + 1);
      expect(again.version, task.version);
      expect(again.note, '');
      expect(again.isSelected, isFalse);
    });

    test('Circle', () {
      // Arrange
      const circle = Circle('c', 0.1, fillColor: 'red');

      // Act
      final again = _again(toJson: circle.toJson, fromJson: Circle.fromJson);

      // Assert
      expect(again.id, circle.id);
      expect(again.radius, circle.radius);
      expect(again.fillColor, circle.fillColor);
    });

    test('Order', () {
      // Arrange
      final order = Order(
        total: const Money(cents: 1, currency: 'EUR'),
        tip: const Money(cents: 2, currency: 'EUR'),
        maybeLines: const <Money?>[null],
        points: <Point>{const Point(x: 0, y: 0)},
        byUnit: const <Unit, Money>{Unit.kilogram: Money(cents: 3, currency: 'EUR')},
        grid: const <List<Money>>[<Money>[]],
        groups: const <String, List<Money?>>{
          'g': <Money?>[null],
        },
        label: const Label('l'),
        figure: const Disc(4),
        audit: Audit(),
        unit: Unit.litre,
      );

      // Act
      final again = _again(toJson: order.toJson, fromJson: Order.fromJson);

      // Assert
      expect(again.total, order.total);
      expect(again.tip, order.tip);
      expect(again.lines, order.lines);
      expect(again.maybeLines, order.maybeLines);
      expect(again.points, order.points);
      expect(again.byName, order.byName);
      expect(again.byUnit, order.byUnit);
      expect(again.grid, order.grid);
      expect(again.groups, order.groups);
      expect(again.label, order.label);
      expect(again.figure, order.figure);
      expect(again.ref.json, order.ref.json);
      expect(again.unit, order.unit);
      expect(again.strict.value, order.strict.value);
      expect(again.note.text, order.note.text);
    });

    test('Parcel', () {
      // Arrange
      final parcel = Parcel(1, id: 'p', weight: 2, note: null, age: const Age(0), unicode: '\u0000')
        ..code = 'c'
        ..count = 0
        ..comment = null
        ..stampedAt = DateTime.utc(10000);

      // Act
      final again = _again(toJson: parcel.toJson, fromJson: Parcel.fromJson);

      // Assert
      expect(again.id, parcel.id);
      expect(again.weight, parcel.weight);
      expect(again.json, parcel.json);
      expect(again.value, parcel.value);
      expect(again.a$b, parcel.a$b);
      expect(again.unicode, parcel.unicode);
      expect(again.note, isNull);
      expect(again.age!.years, 0);
      expect(again.summary, parcel.summary);
      expect(again.code, parcel.code);
      expect(again.count, parcel.count);
      expect(again.comment, isNull);
      expect(again.stampedAt, parcel.stampedAt);
    });

    test('Pair, Sparse and Tree', () {
      // Arrange
      const pair = Pair(1, 2, 3);
      const sparse = Sparse(loose: 1.5, values: <int?>[null], child: Sparse(), pages: <int, String>{1: ''});
      const tree = Tree(
        name: 'r',
        children: <Tree>[Tree(name: 'c')],
      );

      // Act
      final pairAgain = _again(toJson: pair.toJson, fromJson: Pair.fromJson);
      final sparseAgain = _again(toJson: sparse.toJson, fromJson: Sparse.fromJson);
      final treeAgain = _again(toJson: tree.toJson, fromJson: Tree.fromJson);

      // Assert
      expect(<int?>[pairAgain.left, pairAgain.right, pairAgain.extra], <int?>[1, 2, 3]);
      expect(sparseAgain.loose, 1.5);
      expect(sparseAgain.other, isNull);
      expect(sparseAgain.values, <int?>[null]);
      expect(sparseAgain.child!.pages, isEmpty);
      expect(sparseAgain.pages, sparse.pages);
      expect(treeAgain.children.single.name, 'c');
    });
  });

  group('toJson(fromJson(json)) writes the JSON in its usual form', () {
    test('numbers, dates and sets', () {
      // Arrange
      final json = <String, Object?>{
        'id': 't',
        'title': 'x',
        'due_at': '2026-12-04T11:30:00+02:00',
        'labels': <Object?>['a', 'a', 'b'],
        'score': 3,
        '_v': 4.0,
        'weights': <String, Object?>{'red': 1},
        'unknown': true,
      };

      // Act
      final written = Task.fromJson(json).toJson();

      // Assert
      expect(written['due_at'], '2026-12-04T09:30:00.000Z');
      expect(written['labels'], <Object?>['a', 'b']);
      expect(written['_v'], 4);
      expect(written['_v'], isA<int>());
      expect(written['weights'], <String, Object?>{'red': 1.0});
      expect(written.containsKey('unknown'), isFalse);
    });

    test('the missing keys are written with their defaults', () {
      // Act
      final written = Task.fromJson(<String, Object?>{'id': 't', 'title': 'x'}).toJson();

      // Assert
      expect(written['tags'], <Object?>[]);
      expect(written['status'], 'todo');
      expect(written['_v'], 1);
      expect(written['due_at'], isNull);
      expect(written.containsKey('due_at'), isTrue);
    });

    test('a date alone reads at local midnight and is written in full', () {
      // Act
      final written = Task.fromJson(<String, Object?>{'id': 't', 'title': 'x', 'due_at': '2026-12-04'}).toJson();

      // Assert
      expect(written['due_at'], '2026-12-04T00:00:00.000');
    });
  });
}
