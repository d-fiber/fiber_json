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

Matcher _fault({required JsonErrorCode code, String where = r'$'}) => throwsA(
  isA<JsonException>().having((error) => error.code, 'code', code).having((error) => error.where, 'where', where),
);

enum _Level {
  low,
  @JsonValue(1)
  high,
}

final class _ParsedJson extends JsonType<int> {
  const _ParsedJson();

  @override
  int decode(Object? json) => int.parse(const JsonString().decode(json));

  @override
  Object? encode(int value) => '$value';
}

void main() {
  group('int', () {
    test('reads a whole double, refuses one with decimals, a text or a bool', () {
      // Assert
      expect(const JsonInt().decode(3.0), 3);
      expect(const JsonInt().decode(-0.0), 0);
      expect(() => const JsonInt().decode(3.5), _fault(code: JsonErrorCode.wrongType));
      expect(() => const JsonInt().decode('3'), _fault(code: JsonErrorCode.wrongType));
      expect(() => const JsonInt().decode(true), _fault(code: JsonErrorCode.wrongType));
    });

    test('refuses a double too large for an int rather than cut it', () {
      // Assert
      expect(() => const JsonInt().decode(1e20), _fault(code: JsonErrorCode.wrongType));
      expect(() => const JsonInt().decode(9223372036854775808.0), _fault(code: JsonErrorCode.wrongType));
      expect(() => const JsonInt().decode(double.infinity), _fault(code: JsonErrorCode.wrongType));
      expect(() => const JsonInt().decode(double.nan), _fault(code: JsonErrorCode.wrongType));
      expect(const JsonInt().decode(1e18), 1000000000000000000);
    });

    test('keeps the digits past 2^53 that jsonDecode keeps', () {
      // Act
      final read = const JsonInt().decode(jsonDecode('9007199254740993'));

      // Assert
      expect(read, 9007199254740992 + 1);
    });
  });

  group('double and num', () {
    test('read an int as a double, keep -0.0', () {
      // Assert
      expect(const JsonDouble().decode(3), isA<double>());
      expect((const JsonDouble().decode(jsonDecode(jsonEncode(-0.0)))).isNegative, isTrue);
      expect(const JsonNum().decode(3), isA<int>());
      expect(const JsonNum().decode(3.5), 3.5);
    });

    test('NaN and the infinities are refused when written, not read', () {
      // Assert
      for (final value in <double>[double.nan, double.infinity, double.negativeInfinity]) {
        expect(() => const JsonDouble().encode(value), _fault(code: JsonErrorCode.unsupportedValue));
        expect(() => const JsonNum().encode(value), _fault(code: JsonErrorCode.unsupportedValue));
      }
      expect(const JsonDouble().encode(double.maxFinite), double.maxFinite);
      expect(const JsonNum().encode(-0.0), isA<double>());
      expect(const JsonNum().encode(7), 7);
    });
  });

  test('bool refuses 0, 1 and "true"', () {
    // Assert
    for (final value in <Object?>[0, 1, 'true']) {
      expect(() => const JsonBool().decode(value), _fault(code: JsonErrorCode.wrongType));
    }
  });

  group('DateTime', () {
    test('reads UTC, an offset, local time, microseconds', () {
      // Assert
      expect(const JsonDateTime().decode('2026-12-04T09:30:00Z').isUtc, isTrue);
      expect(const JsonDateTime().decode('2026-12-04T11:30:00+02:00'), DateTime.utc(2026, 12, 4, 9, 30));
      expect(const JsonDateTime().decode('2026-12-04T09:30:00').isUtc, isFalse);
      expect(const JsonDateTime().decode('2026-12-04T09:30:00.123456Z').microsecond, 456);
      expect(const JsonDateTime().decode('2026-12-04T09:30:00.1234567Z').microsecond, 456);
    });

    test('reads the forms ISO 8601 allows besides', () {
      // Assert
      expect(const JsonDateTime().decode('2026-12-04'), DateTime(2026, 12, 4));
      expect(const JsonDateTime().decode('20261204'), DateTime(2026, 12, 4));
      expect(const JsonDateTime().decode('2026-12-04 09:30'), DateTime(2026, 12, 4, 9, 30));
      expect(const JsonDateTime().decode('2024-02-29'), DateTime(2024, 2, 29));
    });

    test('refuses a day or a time that does not exist', () {
      // Assert
      for (final text in <String>[
        '2026-13-01',
        '2026-02-29',
        '2026-12-32',
        '2026-12-04T24:00:00Z',
        '2026-12-04T09:60:00Z',
        '2026-12-04T09:30:61Z',
        '20261332',
        '+010000-02-30',
        'yesterday',
        '',
      ]) {
        expect(() => const JsonDateTime().decode(text), _fault(code: JsonErrorCode.unknownValue), reason: text);
      }
    });

    test('writes the year 10000 so that it reads back', () {
      // Arrange
      final date = DateTime.utc(10000, 1, 2);

      // Act
      final written = const JsonDateTime().encode(date);

      // Assert
      expect(written, '+010000-01-02T00:00:00.000Z');
      expect(const JsonDateTime().decode(written), date);
    });

    test('a local date reads back local, a UTC one UTC', () {
      // Arrange
      final local = DateTime(2026, 3, 29, 2, 30);
      final utc = DateTime.utc(2026, 3, 29, 2, 30);

      // Act
      final localAgain = const JsonDateTime().decode(const JsonDateTime().encode(local));
      final utcAgain = const JsonDateTime().decode(const JsonDateTime().encode(utc));

      // Assert
      expect(localAgain, local);
      expect(localAgain.isUtc, isFalse);
      expect(utcAgain, utc);
      expect(utcAgain.isUtc, isTrue);
    });
  });

  test('Duration reads negative microseconds', () {
    // Assert
    expect(const JsonDuration().decode(-5), const Duration(microseconds: -5));
  });

  test('Duration reads the largest microseconds of a 64-bit int', () {
    // Arrange
    final largest = int.parse('9223372036854775807');

    // Act
    final duration = const JsonDuration().decode(largest);

    // Assert
    expect(duration.inMicroseconds, largest);
  }, testOn: 'vm');

  test('Uri refuses what does not parse, and takes any other text', () {
    // Assert
    expect(() => const JsonUri().decode('http://[::1'), _fault(code: JsonErrorCode.unknownValue));
    expect(const JsonUri().decode('not a link').toString(), 'not%20a%20link');
    expect(const JsonUri().decode(''), Uri());
  });

  group('BigInt', () {
    test('reads digits as text or a whole number, negative too', () {
      // Assert
      expect(
        const JsonBigInt().decode('-123456789012345678901234567890'),
        BigInt.parse('-123456789012345678901234567890'),
      );
      expect(const JsonBigInt().decode(42), BigInt.from(42));
    });

    test('refuses spaces, 0x and a number with decimals', () {
      // Assert
      for (final value in <Object?>[' 12', '0x1F', '+1', '1.0', '']) {
        expect(() => const JsonBigInt().decode(value), _fault(code: JsonErrorCode.unknownValue), reason: '$value');
      }
      expect(() => const JsonBigInt().decode(1e30), _fault(code: JsonErrorCode.wrongType));
    });
  });

  group('enums', () {
    const level = JsonEnum<_Level>(values: _Level.values, names: <_Level, Object>{_Level.high: 1});

    test('a @JsonValue number reads from a whole double too', () {
      // Assert
      expect(level.decode(1), _Level.high);
      expect(level.decode(1.0), _Level.high);
    });

    test('an unknown value, an empty text, null or a bool is refused', () {
      // Assert
      expect(() => level.decode('medium'), _fault(code: JsonErrorCode.unknownValue));
      expect(() => level.decode(''), _fault(code: JsonErrorCode.unknownValue));
      expect(() => level.decode(2), _fault(code: JsonErrorCode.unknownValue));
      expect(() => level.decode(null), _fault(code: JsonErrorCode.wrongType));
      expect(() => level.decode(true), _fault(code: JsonErrorCode.wrongType));
    });

    test('an unknown enum key of a map names the key', () {
      // Arrange
      const byLevel = JsonMap<_Level, int>(
        key: JsonEnum<_Level>(values: _Level.values),
        value: JsonInt(),
      );

      // Assert
      expect(
        () => byLevel.decode(<String, Object?>{'low': 1, 'mid': 2}),
        _fault(code: JsonErrorCode.unknownValue, where: 'mid'),
      );
    });
  });

  group('int keys', () {
    const pages = JsonMap<int, String>(key: JsonIntKey(), value: JsonString());

    test('read digits with a minus', () {
      // Assert
      expect(pages.decode(<String, Object?>{'1': 'a', '0': 'b', '-7': 'c'}), <int, String>{1: 'a', 0: 'b', -7: 'c'});
    });

    test('refuse spaces, a plus, 0x, a text, an int too large, leading zeros and minus zero', () {
      // Assert
      for (final key in <String>[' 1', '+1', '0x1F', 'one', '', '99999999999999999999', '01', '-0']) {
        expect(
          () => pages.decode(<String, Object?>{key: 'a'}),
          throwsA(isA<JsonException>().having((error) => error.code, 'code', JsonErrorCode.unknownValue)),
          reason: key,
        );
      }
    });

    test('refuse two keys that read as the same int', () {
      // Assert
      expect(
        () => pages.decode(<String, Object?>{'0': 'a', '-0': 'b'}),
        _fault(code: JsonErrorCode.unknownValue, where: '-0'),
      );
    });
  });

  group('collections', () {
    test('a set reads a value written twice once', () {
      // Assert
      expect(const JsonSet<int>(JsonInt()).decode(<Object?>[1, 1, 2]), <int>{1, 2});
    });

    test('an empty text is a text', () {
      // Assert
      expect(const JsonString().decode(''), '');
    });

    test('a map of any kind with text keys is an object, as a platform channel gives it', () {
      // Assert
      expect(
        const JsonMap<String, int>(key: JsonString(), value: JsonInt()).decode(<Object?, Object?>{'a': 1}),
        <String, int>{'a': 1},
      );
      expect(
        JsonModel<int>(
          decode: (json) => json.length,
          encode: (value) => <String, Object?>{},
        ).decode(<Object?, Object?>{'a': 1}),
        1,
      );
    });

    test('a map with keys that are not texts says so', () {
      // Assert
      expect(
        () => const JsonMap<String, int>(key: JsonString(), value: JsonInt()).decode(<Object?, Object?>{1: 1}),
        throwsA(
          isA<JsonException>().having(
            (error) => error.message,
            'message',
            'expected an object, found a map with keys of int',
          ),
        ),
      );
    });

    test('a model refuses a list, a text or null in place of its object', () {
      // Arrange
      final model = JsonModel<int>(decode: (json) => json.length, encode: (value) => <String, Object?>{});

      // Assert
      for (final value in <Object?>[<Object?>[], 'text', null]) {
        expect(() => model.decode(value), _fault(code: JsonErrorCode.wrongType), reason: '$value');
      }
    });
  });

  group('read', () {
    test('a missing or null key takes the default of a non-nullable type', () {
      // Assert
      expect(const JsonInt().read(json: <String, Object?>{}, key: 'a', orElse: () => 7), 7);
      expect(const JsonInt().read(json: <String, Object?>{'a': null}, key: 'a', orElse: () => 7), 7);
    });

    test('only a missing key takes the default of a nullable type', () {
      // Arrange
      const type = JsonNullable<int>(JsonInt());

      // Assert
      expect(type.read(json: <String, Object?>{}, key: 'a', orElse: () => 7), 7);
      expect(type.read(json: <String, Object?>{'a': null}, key: 'a', orElse: () => 7), isNull);
    });

    test('a null for a non-nullable type without default is a wrong type', () {
      // Assert
      expect(
        () => const JsonInt().read(json: <String, Object?>{'a': null}, key: 'a'),
        _fault(code: JsonErrorCode.wrongType, where: 'a'),
      );
    });
  });

  group('errors', () {
    test('name the place through lists in maps in lists', () {
      // Arrange
      const type = JsonList<Map<String, List<int>>>(
        JsonMap<String, List<int>>(key: JsonString(), value: JsonList<int>(JsonInt())),
      );

      // Assert
      expect(
        () => type.decode(<Object?>[
          <String, Object?>{},
          <String, Object?>{
            'ok': <Object?>[1],
            'bad key': <Object?>[1, 2, 'x'],
          },
        ]),
        _fault(code: JsonErrorCode.wrongType, where: '[1]["bad key"][2]'),
      );
    });

    test('never write a long value in full', () {
      // Act
      final message = JsonException.wrongType(expected: 'a number', found: 'x' * 100000).message;

      // Assert
      expect(message.length, lessThan(100));
      expect(JsonException.describe(List<int>.filled(100000, 1)), 'a list');
      expect(JsonException.describe(<String, Object?>{'a': 1}), 'an object');
    });

    test('a JsonType that throws something else names the place, and keeps the cause', () {
      // Arrange
      const type = JsonList<int?>(JsonNullable<int>(_ParsedJson()));

      // Act
      final read = type.decode(<Object?>['1', null]);

      // Assert
      expect(read, <int?>[1, null]);
      expect(
        () => type.decode(<Object?>[null, 'one']),
        throwsA(
          isA<JsonException>()
              .having((error) => error.code, 'code', JsonErrorCode.invalidValue)
              .having((error) => error.where, 'where', '[1]')
              .having((error) => error.cause, 'cause', isA<FormatException>()),
        ),
      );
    });

    test('cut a long message of a cause', () {
      // Act
      final error = JsonException.invalid(StateError('x' * 1000));

      // Assert
      expect(error.message.length, lessThanOrEqualTo(203));
    });
  });

  group('writing', () {
    test('a list, a set and a map name the item at fault', () {
      // Assert
      expect(
        () => const JsonList<double>(JsonDouble()).encode(<double>[1, double.nan]),
        _fault(code: JsonErrorCode.unsupportedValue, where: '[1]'),
      );
      expect(
        () => const JsonSet<num>(JsonNum()).encode(<num>{1, double.infinity}),
        _fault(code: JsonErrorCode.unsupportedValue, where: '[1]'),
      );
      expect(
        () => const JsonMap<_Level, double>(
          key: JsonEnum<_Level>(values: _Level.values),
          value: JsonDouble(),
        ).encode(<_Level, double>{_Level.low: double.nan}),
        _fault(code: JsonErrorCode.unsupportedValue, where: 'low'),
      );
    });

    test('a field names its key, and wraps what a toJson throws', () {
      // Assert
      expect(
        () => const JsonDouble().write(value: double.nan, key: 'a.b'),
        _fault(code: JsonErrorCode.unsupportedValue, where: '["a.b"]'),
      );
      expect(
        () => JsonModel<int>(
          decode: (json) => 0,
          encode: (value) => throw StateError('broken'),
        ).write(value: 1, key: 'item'),
        throwsA(
          isA<JsonException>()
              .having((error) => error.code, 'code', JsonErrorCode.invalidValue)
              .having((error) => error.where, 'where', 'item')
              .having((error) => error.cause, 'cause', isA<StateError>()),
        ),
      );
    });

    test('a stack overflow goes through as it is', () {
      // Assert
      expect(
        () => JsonModel<int>(
          decode: (json) => 0,
          encode: (value) => throw const StackOverflowError(),
        ).write(value: 1, key: 'item'),
        throwsA(isA<StackOverflowError>()),
      );
    });

    test('Object? writes the values of JSON and refuses the others', () {
      // Assert
      expect(const JsonAny().encode(<String, Object?>{'a': null}), {'a': null});
      expect(
        () => const JsonAny().encode(<Object?>[
          <String, Object?>{'when': DateTime(2026)},
        ]),
        _fault(code: JsonErrorCode.unsupportedValue, where: '[0].when'),
      );
      expect(() => const JsonAny().encode(Duration.zero), _fault(code: JsonErrorCode.unsupportedValue));
    });
  });

  group('an enum with a fallback', () {
    const level = JsonEnum<_Level>(
      values: _Level.values,
      names: <_Level, Object>{_Level.high: 1},
      fallback: _Level.low,
    );

    test('reads an unknown text or number as it', () {
      // Assert
      expect(level.decode('medium'), _Level.low);
      expect(level.decode(7), _Level.low);
      expect(level.decode(1), _Level.high);
      expect(level.decode(1.0), _Level.high);
    });

    test('refuses null, a bool, a list', () {
      // Assert
      expect(() => level.decode(null), _fault(code: JsonErrorCode.wrongType));
      expect(() => level.decode(true), _fault(code: JsonErrorCode.wrongType));
      expect(() => level.decode(<Object?>[]), _fault(code: JsonErrorCode.wrongType));
    });
  });

  group('JsonException', () {
    test(r'writes $ for the root', () {
      // Act
      const error = JsonException(code: JsonErrorCode.wrongType, message: 'x');

      // Assert
      expect(error.where, r'$');
      expect('$error', r'JsonException(wrongType) at $: x.');
    });

    test('shortens a very long path when printed, not in where', () {
      // Act
      final error = JsonException(
        code: JsonErrorCode.tooDeep,
        message: 'x',
        path: <String>[for (var index = 0; index < 100; index++) 'next'],
      );

      // Assert
      expect(error.where.split('.'), hasLength(100));
      expect(
        '$error',
        'JsonException(tooDeep) at next.next.next.next.next.next.next.next '
            '... 84 more ... next.next.next.next.next.next.next.next: x.',
      );
    });
  });
}
