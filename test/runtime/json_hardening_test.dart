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

/// Whether the tests run on the web, where an `int` is a double.
const bool _isWeb = identical(0, 0.0);

final class _Point {
  const _Point();

  Map<String, Object?> toJson() => <String, Object?>{'x': 1};
}

final class _Stamp {
  const _Stamp();

  Object? toJson() => DateTime(2026);
}

final class _Broken {
  const _Broken();

  Object? toJson() => throw StateError('broken');
}

List<Object?> _nested(int depth) {
  var list = <Object?>[0];
  for (var level = 0; level < depth; level++) {
    list = <Object?>[list];
  }
  return list;
}

void main() {
  group('a BigInt written as text', () {
    test('reads up to JsonBigInt.maxDigits characters', () {
      // Arrange
      final digits = '-${'9' * (JsonBigInt.maxDigits - 1)}';

      // Act
      final value = const JsonBigInt().decode(digits);

      // Assert
      expect('$value', digits);
    });

    test('refuses a longer text before it parses it', () {
      // Arrange
      final digits = '1' * 1000000;
      final stopwatch = Stopwatch()..start();

      // Act
      void decode() => const JsonBigInt().decode(digits);

      // Assert
      expect(decode, _fault(code: JsonErrorCode.unknownValue));
      expect(stopwatch.elapsedMilliseconds, lessThan(100));
    });
  });

  group('numbers that JSON cannot write', () {
    for (final value in <double>[double.nan, double.infinity, double.negativeInfinity]) {
      test('$value is refused when read, as when written', () {
        // Assert
        expect(() => const JsonDouble().decode(value), _fault(code: JsonErrorCode.unsupportedValue));
        expect(() => const JsonNum().decode(value), _fault(code: JsonErrorCode.unsupportedValue));
        expect(
          () => const JsonAny().decode(<Object?>[value]),
          _fault(code: JsonErrorCode.unsupportedValue, where: '[0]'),
        );
        expect(
          () => const JsonAny().encode(<Object?>[value]),
          _fault(code: JsonErrorCode.unsupportedValue, where: '[0]'),
        );
      });
    }

    test('a text is still a wrong type', () {
      // Assert
      expect(() => const JsonDouble().decode('1.5'), _fault(code: JsonErrorCode.wrongType));
      expect(() => const JsonNum().decode('1.5'), _fault(code: JsonErrorCode.wrongType));
    });
  });

  group('an Object? field', () {
    test('reads a copy that a change to the decoded value does not reach', () {
      // Arrange
      final list = <Object?>[
        1,
        <String, Object?>{'a': 2},
      ];

      // Act
      final read = const JsonAny().decode(list)! as List<Object?>;
      list.add(3);
      (list[1]! as Map<String, Object?>)['b'] = 4;

      // Assert
      expect(read, <Object?>[
        1,
        <String, Object?>{'a': 2},
      ]);
      expect(() => read.add(5), throwsUnsupportedError);
      expect(() => (read[1]! as Map<String, Object?>)['c'] = 6, throwsUnsupportedError);
    });

    test('refuses a value nested deeper than Json.maxDepth when read, as when written', () {
      // Arrange
      final deep = _nested(Json.maxDepth + 1);

      // Assert
      expect(
        () => const JsonAny().decode(deep),
        throwsA(isA<JsonException>().having((error) => error.code, 'code', JsonErrorCode.tooDeep)),
      );
      expect(
        () => const JsonAny().encode(deep),
        throwsA(isA<JsonException>().having((error) => error.code, 'code', JsonErrorCode.tooDeep)),
      );
    });

    test('refuses a value that is not of JSON when read, with its path', () {
      // Assert
      expect(
        () => const JsonAny().decode(<String, Object?>{
          'when': <Object?>[DateTime(2026)],
        }),
        _fault(code: JsonErrorCode.wrongType, where: 'when[0]'),
      );
      expect(() => const JsonAny().decode(<Object?, Object?>{1: 'a'}), throwsA(isA<JsonException>()));
    });

    test('writes an object by its toJson, and refuses what it gives that is not of JSON', () {
      // Assert
      expect(const JsonAny().encode(<Object?>[const _Point()]), <Object?>[
        <String, Object?>{'x': 1},
      ]);
      expect(() => const JsonAny().encode(const _Stamp()), _fault(code: JsonErrorCode.unsupportedValue));
      expect(() => const JsonAny().encode(Object()), _fault(code: JsonErrorCode.unsupportedValue));
    });

    test('lets what a toJson throws go through', () {
      // Assert
      expect(
        () => const JsonAny().encode(<Object?>[const _Broken()]),
        throwsA(isA<JsonException>().having((error) => error.cause, 'cause', isA<StateError>())),
      );
    });
  });

  group('an int key', () {
    test('reads past 2^53 only where an int holds it exactly', () {
      // Act
      int decode() => const JsonIntKey().decode('9007199254740993');

      // Assert
      if (_isWeb) {
        expect(decode, _fault(code: JsonErrorCode.unknownValue));
      } else {
        expect('${decode()}', '9007199254740993');
      }
    });

    test('refuses a key that is not written canonically', () {
      // Assert
      for (final key in <String>['007', '-0', '-0012', '00']) {
        expect(() => const JsonIntKey().decode(key), _fault(code: JsonErrorCode.unknownValue), reason: key);
      }
    });

    test('reads the keys it writes', () {
      // Assert
      expect(const JsonIntKey().decode('0'), 0);
      expect(const JsonIntKey().decode('-12'), -12);
      expect(const JsonIntKey().decode('-9007199254740991'), -9007199254740991);
    });

    test('a map keyed by int writes back the keys it read', () {
      // Arrange
      const type = JsonMap<int, int>(key: JsonIntKey(), value: JsonInt());
      final json = <String, Object?>{'7': 1, '0': 2, '-3': 3};

      // Act
      final written = type.encode(type.decode(json));

      // Assert
      expect(written, json);
    });
  });

  group('a date', () {
    for (final text in <String>[
      '2026-12-04T09:30:00+99:99',
      '2026-12-04T09:30:00+24:00',
      '2026-12-04T09:30:00-23:60',
      '2026-12-04T09:30:00+0560',
      '2026-12-04 09:30+25',
      '20261204T093000.5-2400',
    ]) {
      test('refuses the offset of $text', () {
        // Assert
        expect(() => const JsonDateTime().decode(text), _fault(code: JsonErrorCode.unknownValue));
      });
    }

    test('reads the offsets that exist', () {
      // Act
      final dates = <String>[
        '2026-12-04T09:30:00+23:59',
        '2026-12-04T09:30:00-12:00',
        '2026-12-04T09:30:00+0530',
        '2026-12-04T09:30+05',
        '2026-12-04',
        '2026-12-04T09:30:00Z',
      ].map((text) => const JsonDateTime().decode(text).toUtc().toIso8601String());

      // Assert
      expect(dates, <String>[
        '2026-12-03T09:31:00.000Z',
        '2026-12-04T21:30:00.000Z',
        '2026-12-04T04:00:00.000Z',
        '2026-12-04T04:30:00.000Z',
        DateTime(2026, 12, 4).toUtc().toIso8601String(),
        '2026-12-04T09:30:00.000Z',
      ]);
    });
  });
}
