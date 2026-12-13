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

import '../support/models/cents.dart';
import '../support/models/shape.dart';
import '../support/models/tag.dart';
import '../support/models/task.dart';

void main() {
  group('Task', () {
    final full = <String, Object?>{
      'id': 't1',
      'title': 'Write the tests',
      'due_at': '2026-12-04T09:30:00.000Z',
      'tags': <Object?>[
        <String, Object?>{
          'name': 'work',
          'price': 250,
          'history': <Object?>[100, 200],
        },
      ],
      'status': 'in_progress',
      'counts_by_day': <String, Object?>{'monday': 2},
      'weights': <String, Object?>{'red': 0.5},
      'pages': <String, Object?>{'1': 'intro'},
      'labels': <Object?>['a', 'b'],
      'estimate': 3000000,
      'link': 'https://example.com/tasks/t1',
      'big_number': '123456789012345678901234567890',
      'extra': <String, Object?>{'any': true},
      'score': 4.5,
      '_v': 3,
      'note': 'later',
    };

    test('reads every field from its key', () {
      // Act
      final task = Task.fromJson(full);

      // Assert
      expect(task.id, 't1');
      expect(task.dueAt, DateTime.utc(2026, 12, 4, 9, 30));
      expect(task.tags.single.name, 'work');
      expect(task.tags.single.price, const Cents(250));
      expect(task.tags.single.history, <Cents>[const Cents(100), const Cents(200)]);
      expect(task.status, Status.inProgress);
      expect(task.countsByDay, <String, int>{'monday': 2});
      expect(task.weights, <Color, double>{Color.red: 0.5});
      expect(task.pages, <int, String>{1: 'intro'});
      expect(task.labels, <String>{'a', 'b'});
      expect(task.estimate, const Duration(seconds: 3));
      expect(task.link, Uri.parse('https://example.com/tasks/t1'));
      expect(task.bigNumber, BigInt.parse('123456789012345678901234567890'));
      expect(task.extra, <String, Object?>{'any': true});
      expect(task.score, 4.5);
      expect(task.version, 3);
      expect(task.note, 'later');
      expect(task.isSelected, isFalse);
    });

    test('writes back the JSON it read, through jsonEncode', () {
      // Act
      final written = jsonDecode(jsonEncode(Task.fromJson(full)));

      // Assert
      expect(written, full);
    });

    test('takes the defaults of the constructor for the missing keys', () {
      // Act
      final task = Task.fromJson(<String, Object?>{'id': 't2', 'title': 'Rest'});

      // Assert
      expect(task.tags, isEmpty);
      expect(task.status, Status.todo);
      expect(task.dueAt, isNull);
      expect(task.version, 1);
      expect(task.note, isNull);
    });

    test('names the key at fault, through the nested models', () {
      // Assert
      expect(
        () => Task.fromJson(<String, Object?>{
          ...full,
          'tags': <Object?>[
            <String, Object?>{'name': 'a'},
            <String, Object?>{'name': 'b', 'price': 'free'},
          ],
        }),
        throwsA(
          isA<JsonException>()
              .having((error) => error.where, 'where', 'tags[1].price')
              .having((error) => error.code, 'code', JsonErrorCode.wrongType),
        ),
      );
      expect(
        () => Task.fromJson(<String, Object?>{'id': 't3'}),
        throwsA(
          isA<JsonException>()
              .having((error) => error.where, 'where', 'title')
              .having((error) => error.code, 'code', JsonErrorCode.missingKey),
        ),
      );
      expect(
        () => Task.fromJson(<String, Object?>{...full, 'status': 'done'}),
        throwsA(
          isA<JsonException>()
              .having((error) => error.where, 'where', 'status')
              .having((error) => error.message, 'message', contains('todo, in_progress, 9')),
        ),
      );
    });

    test('a Tag is written alone too', () {
      // Act
      final tag = Tag.fromJson(<String, Object?>{'name': 'home'});

      // Assert
      expect(tag.toJson(), <String, Object?>{'name': 'home', 'price': null, 'history': <Object?>[]});
    });
  });

  group('Circle, through an import with a prefix', () {
    test('reads positional parameters and the fields of its superclass', () {
      // Act
      final circle = Circle.fromJson(<String, Object?>{'id': 'c1', 'radius': 2, 'fill-color': 'red'});

      // Assert
      expect(circle.id, 'c1');
      expect(circle.radius, 2.0);
      expect(circle.fillColor, 'red');
    });

    test('leaves out the null keys with isNullIncluded: false', () {
      // Act
      final json = const Circle('c2', 1).toJson();

      // Assert
      expect(json, <String, Object?>{'id': 'c2', 'radius': 1.0});
    });
  });

  test('a model with fromJson: false is only written', () {
    // Act
    final json = const _Week(12).toJson();

    // Assert
    expect(json, <String, Object?>{'TotalCount': 12});
  });
}

final class _Week extends Summary {
  const _Week(super.totalCount);
}
