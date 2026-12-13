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

import '../support/models/edge.dart';
import '../support/models/reading.dart';
import '../support/models/task.dart';

Matcher _fault({required JsonErrorCode code, required String where, String message = ''}) => throwsA(
  isA<JsonException>()
      .having((error) => error.code, 'code', code)
      .having((error) => error.where, 'where', where)
      .having((error) => error.message, 'message', contains(message)),
);

void main() {
  group('toJson refuses NaN and the infinities', () {
    test('in a double or a num field, naming the field', () {
      // Assert
      expect(
        const Reading(value: double.nan).toJson,
        _fault(
          code: JsonErrorCode.unsupportedValue,
          where: 'value',
          message: 'expected a finite number, found NaN (double)',
        ),
      );
      expect(
        const Reading(delta: double.negativeInfinity).toJson,
        _fault(code: JsonErrorCode.unsupportedValue, where: 'delta'),
      );
    });

    test('in a list or a map, naming the item', () {
      // Assert
      expect(
        const Reading(series: <double>[1, double.infinity]).toJson,
        _fault(code: JsonErrorCode.unsupportedValue, where: 'series[1]'),
      );
      expect(
        const Reading(totals: <String, num>{'a.b': double.nan}).toJson,
        _fault(code: JsonErrorCode.unsupportedValue, where: 'totals["a.b"]'),
      );
    });

    test('in a nested model, with the whole path', () {
      // Arrange
      const station = Station(
        name: 'north',
        readings: <Reading>[
          Reading(),
          Reading(extra: <String, Object?>{'peak': double.nan}),
        ],
      );

      // Assert
      expect(station.toJson, _fault(code: JsonErrorCode.unsupportedValue, where: 'readings[1].extra.peak'));
    });

    test('and writes finite numbers as they are', () {
      // Act
      final json = const Reading(value: 2.5, delta: 3, series: <double>[double.maxFinite]).toJson();

      // Assert
      expect(jsonDecode(jsonEncode(json)), json);
    });
  });

  group('an enum with a fallback', () {
    test('reads an unknown text or number as the fallback', () {
      // Act
      final read = Reading.fromJson(<String, Object?>{
        'unit': 'kelvin',
        'units': <Object?>['celsius', 'F', 'rankine', 7],
      });

      // Assert
      expect(read.unit, Unit.unknown);
      expect(read.units, <Unit>[Unit.celsius, Unit.fahrenheit, Unit.unknown, Unit.unknown]);
    });

    test('still refuses a value of another type', () {
      // Assert
      expect(
        () => Reading.fromJson(<String, Object?>{'unit': true}),
        _fault(code: JsonErrorCode.wrongType, where: 'unit'),
      );
      expect(
        () => Reading.fromJson(<String, Object?>{
          'units': <Object?>[null],
        }),
        _fault(code: JsonErrorCode.wrongType, where: 'units[0]'),
      );
    });

    test('never falls back for the key of a map', () {
      // Assert
      expect(
        () => Reading.fromJson(<String, Object?>{
          'counts': <String, Object?>{'celsius': 1, 'kelvin': 2},
        }),
        _fault(code: JsonErrorCode.unknownValue, where: 'counts.kelvin'),
      );
    });

    test('takes the fallback of its field, deep in lists and maps', () {
      // Act
      final read = Reading.fromJson(<String, Object?>{
        'qualities': <String, Object?>{
          'monday': <Object?>['good', 'excellent'],
        },
      });

      // Assert
      expect(read.qualities['monday'], <Quality>[Quality.good, Quality.bad]);
    });

    test('without one, refuses an unknown value with its path and the known ones', () {
      // Assert
      expect(
        () => Reading.fromJson(<String, Object?>{'quality': 'excellent'}),
        _fault(
          code: JsonErrorCode.unknownValue,
          where: 'quality',
          message: 'expected one of good, bad, found "excellent"',
        ),
      );
    });
  });

  group('the root of fromJson', () {
    test(r'refuses a value that is not an object, at $', () {
      // Assert
      for (final body in <String>['[1]', '"task"', '42', 'null', 'true']) {
        expect(
          () => Task.fromJson(jsonDecode(body)),
          _fault(code: JsonErrorCode.wrongType, where: r'$', message: 'expected an object'),
          reason: body,
        );
      }
    });

    test('reads a map of a platform channel whose keys are texts', () {
      // Act
      final task = Task.fromJson(<Object?, Object?>{'id': '1', 'title': 'a'});

      // Assert
      expect(task.title, 'a');
    });

    test(r'a constructor that throws is wrapped at $, with its cause', () {
      // Assert
      expect(
        () => Age.fromJson(<String, Object?>{'years': -1}),
        throwsA(
          isA<JsonException>()
              .having((error) => error.where, 'where', r'$')
              .having((error) => error.toString(), 'text', contains(r'at $:')),
        ),
      );
    });
  });
}
