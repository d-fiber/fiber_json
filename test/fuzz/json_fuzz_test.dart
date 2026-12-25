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

@Tags(<String>['fuzz'])
@Timeout(Duration(minutes: 5))
library;

import 'dart:convert';

import 'package:fiber_json/fiber_json.dart';
import 'package:test/test.dart';

/// A generator of values that gives the same values for the same seed.
final class _Seeded {
  int _state;

  _Seeded(this._state);

  int next(int bound) {
    _state = (_state * 1103515245 + 12345) & 0x7fffffff;
    return _state % bound;
  }

  Object? value({required int depth}) => switch (next(depth > 4 ? 6 : 8)) {
    0 => null,
    1 => next(2) == 0,
    2 => next(2000000) - 1000000,
    3 => (next(2000000) - 1000000) / (1 + next(97)),
    4 => text(),
    5 => '${next(10)}${next(10)}',
    6 => <Object?>[for (var index = 0; index < next(4); index++) value(depth: depth + 1)],
    _ => <String, Object?>{for (var index = 0; index < next(4); index++) text(): value(depth: depth + 1)},
  };

  String text() {
    const pool = <int>[0x41, 0x7A, 0x22, 0x5C, 0x0A, 0x00, 0xE9, 0x202E, 0x1F600];
    return String.fromCharCodes(<int>[for (var index = 0; index < next(5); index++) pool[next(pool.length)]]);
  }
}

void main() {
  test('20 000 seeded values of JSON read and write back the same through an Object? field', () {
    // Arrange
    final seeded = _Seeded(162);
    final failures = <String>[];

    // Act
    for (var round = 0; round < 20000; round++) {
      final value = seeded.value(depth: 0);
      final read = const JsonAny().decode(jsonDecode(jsonEncode(value)));
      final written = jsonEncode(const JsonAny().encode(read));
      if (written != jsonEncode(value)) failures.add(jsonEncode(value));
    }

    // Assert
    expect(failures, isEmpty);
  });

  test('5 000 seeded dates in UTC read back the same', () {
    // Arrange
    final seeded = _Seeded(162);
    final failures = <String>[];

    // Act
    for (var round = 0; round < 5000; round++) {
      final date = DateTime.utc(
        1 + seeded.next(9999),
        1 + seeded.next(12),
        1 + seeded.next(31),
        seeded.next(24),
        seeded.next(60),
        seeded.next(60),
        seeded.next(1000),
      );
      final text = const JsonDateTime().encode(date)! as String;
      if (const JsonDateTime().decode(text) != date) failures.add(text);
    }

    // Assert
    expect(failures, isEmpty);
  });

  test('a BigInt written as a text of a million digits is refused within 50 ms', () {
    // Arrange
    final digits = '7' * 1000000;
    final stopwatch = Stopwatch()..start();

    // Act
    void decode() => const JsonBigInt().decode(digits);

    // Assert
    expect(decode, throwsA(isA<JsonException>()));
    expect(stopwatch.elapsedMilliseconds, lessThan(50));
  });
}
