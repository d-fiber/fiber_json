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
import 'package:test/test.dart';

Matcher _fault({required JsonErrorCode code, String where = r'$'}) => throwsA(
  isA<JsonException>().having((error) => error.code, 'code', code).having((error) => error.where, 'where', where),
);

enum _Mood { calm, busy }

void main() {
  group('values', () {
    test('read what jsonDecode gives and write it back', () {
      // Assert
      expect(const JsonString().decode('a'), 'a');
      expect(const JsonInt().decode(3), 3);
      expect(const JsonInt().decode(3.0), 3);
      expect(const JsonDouble().decode(3), 3.0);
      expect(const JsonNum().decode(2.5), 2.5);
      expect(const JsonBool().decode(true), isTrue);
      expect(const JsonDateTime().decode('2026-12-04T09:30:00.000Z'), DateTime.utc(2026, 12, 4, 9, 30));
      expect(const JsonDateTime().encode(DateTime.utc(2026, 12, 4, 9, 30)), '2026-12-04T09:30:00.000Z');
      expect(const JsonDuration().decode(1500), const Duration(microseconds: 1500));
      expect(const JsonDuration().encode(const Duration(seconds: 1)), 1000000);
      expect(const JsonUri().decode('https://a.b/c'), Uri.parse('https://a.b/c'));
      expect(
        const JsonBigInt().decode('123456789012345678901234567890'),
        BigInt.parse('123456789012345678901234567890'),
      );
      expect(const JsonBigInt().encode(BigInt.two), '2');
      expect(const JsonAny().decode(<Object?>[1, 'a']), <Object?>[1, 'a']);
      expect(const JsonNullable<int>(JsonInt()).decode(null), isNull);
    });

    test('refuse a value of another type, and say what came', () {
      // Assert
      expect(() => const JsonString().decode(42), _fault(code: JsonErrorCode.wrongType));
      expect(() => const JsonInt().decode(2.5), _fault(code: JsonErrorCode.wrongType));
      expect(() => const JsonBool().decode('true'), _fault(code: JsonErrorCode.wrongType));
      expect(() => const JsonInt().decode(null), _fault(code: JsonErrorCode.wrongType));
      expect(() => const JsonDateTime().decode('yesterday'), _fault(code: JsonErrorCode.unknownValue));
      expect(
        () => const JsonString().decode(42),
        throwsA(isA<JsonException>().having((error) => error.message, 'message', 'expected a text, found 42 (int)')),
      );
    });
  });

  group('enums', () {
    const mood = JsonEnum<_Mood>(values: _Mood.values, names: <_Mood, Object>{_Mood.busy: 'BUSY'});

    test('read their names, or the names given', () {
      // Assert
      expect(mood.decode('calm'), _Mood.calm);
      expect(mood.decode('BUSY'), _Mood.busy);
      expect(mood.encode(_Mood.busy), 'BUSY');
    });

    test('refuse a name of no value, and list the names', () {
      // Assert
      expect(
        () => mood.decode('busy'),
        throwsA(
          isA<JsonException>()
              .having((error) => error.code, 'code', JsonErrorCode.unknownValue)
              .having((error) => error.message, 'message', contains('calm, BUSY')),
        ),
      );
    });
  });

  group('collections', () {
    test('name the index or the key at fault', () {
      // Arrange
      const lists = JsonMap<String, List<int>>(key: JsonString(), value: JsonList<int>(JsonInt()));

      // Assert
      expect(
        lists.decode(<String, Object?>{
          'a': <Object?>[1, 2],
        }),
        <String, List<int>>{
          'a': <int>[1, 2],
        },
      );
      expect(
        () => lists.decode(<String, Object?>{
          'a': <Object?>[1, 'two'],
        }),
        _fault(code: JsonErrorCode.wrongType, where: 'a[1]'),
      );
    });

    test('write int keys as texts, and read them back', () {
      // Arrange
      const pages = JsonMap<int, String>(key: JsonIntKey(), value: JsonString());

      // Act
      final written = pages.encode(<int, String>{1: 'one'});

      // Assert
      expect(written, <String, Object?>{'1': 'one'});
      expect(pages.decode(written), <int, String>{1: 'one'});
      expect(() => pages.decode(<String, Object?>{'x': 'one'}), _fault(code: JsonErrorCode.unknownValue, where: 'x'));
    });

    test('give lists, sets and maps that cannot change', () {
      // Act
      final list = const JsonList<int>(JsonInt()).decode(<Object?>[1]);

      // Assert
      expect(() => list.add(2), throwsUnsupportedError);
    });
  });

  group('read', () {
    test('a missing key is a fault, unless the type takes null', () {
      // Assert
      expect(
        () => const JsonInt().read(json: <String, Object?>{}, key: 'count'),
        _fault(code: JsonErrorCode.missingKey, where: 'count'),
      );
      expect(const JsonNullable<int>(JsonInt()).read(json: <String, Object?>{}, key: 'count'), isNull);
    });

    test('orElse fills a missing or null key', () {
      // Assert
      expect(const JsonInt().read(json: <String, Object?>{}, key: 'count', orElse: () => 7), 7);
      expect(const JsonInt().read(json: <String, Object?>{'count': null}, key: 'count', orElse: () => 7), 7);
    });
  });

  test('JsonException writes its path as Dart does', () {
    // Act
    final error = const JsonException(
      code: JsonErrorCode.wrongType,
      message: 'expected a text, found 42 (int)',
    ).inside('due_at').inside('[2]').inside('tasks');

    // Assert
    expect(error.where, 'tasks[2].due_at');
    expect('$error', 'JsonException(wrongType) at tasks[2].due_at: expected a text, found 42 (int).');
  });
}
