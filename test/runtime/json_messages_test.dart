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

final class _BrokenInside {
  const _BrokenInside();

  Object? toJson() => throw NoSuchMethodError.withInvocation(this, Invocation.method(#missing, const <Object?>[]));
}

final class _Plain {
  const _Plain();
}

/// The text of the [JsonException] that [action] throws.
String _messageOf(void Function() action) {
  try {
    action();
  } on JsonException catch (error) {
    return error.toString();
  }
  return '';
}

/// The code of the [JsonException] that [action] throws, or the type of what else it throws.
Object? _faultOf(void Function() action) {
  try {
    action();
  } on JsonException catch (error) {
    return error.code;
  } on Object catch (error) {
    return error.runtimeType;
  }
  return null;
}

void main() {
  group('messages of the faults', () {
    test('a text cut in a message keeps its surrogate pairs whole', () {
      // Arrange
      final text = '${'a' * 39}\u{1F600}tail';

      // Act
      final message = _messageOf(() => const JsonInt().decode(text));

      // Assert
      expect(utf8.decode(utf8.encode(message)), message);
    });

    test('a long text that is not JSON keeps its surrogate pairs whole', () {
      // Arrange
      final text = '${'a' * 199}\u{1F600}tail';

      // Act
      final message = JsonException.invalid(text).toString();

      // Assert
      expect(utf8.decode(utf8.encode(message)), message);
    });

    test('a key with an escape of the terminal is written escaped in the path', () {
      // Arrange
      const type = JsonMap<String, int>(key: JsonString(), value: JsonInt());
      final json = <String, Object?>{'name\u001bMforged\u0007': 'x'};

      // Act
      final message = _messageOf(() => type.decode(json));

      // Assert
      expect(message, allOf(isNot(contains('\u001b')), isNot(contains('\u0007'))));
    });

    test('a value with a line break does not break the message on two lines', () {
      // Arrange
      const text = 'x\nJsonException(missingKey) at forged';

      // Act
      final message = _messageOf(() => const JsonInt().decode(text));

      // Assert
      expect(message, isNot(contains('\n')));
    });
  });

  group('a value written with its toJson', () {
    test('a NoSuchMethodError thrown inside a toJson is not reported as a value without toJson', () {
      // Arrange
      const value = <String, Object?>{'inner': _BrokenInside()};

      // Act
      final fault = _faultOf(() => const JsonAny().encode(value));

      // Assert
      expect(fault, isNot(JsonErrorCode.unsupportedValue));
    });

    test('a value without toJson is still refused as such', () {
      // Arrange
      const value = <String, Object?>{'inner': _Plain()};

      // Act
      final fault = _faultOf(() => const JsonAny().encode(value));

      // Assert
      expect(fault, JsonErrorCode.unsupportedValue);
    });
  });

  group('an enum', () {
    test('a decimal number given for an enum is refused as an unknown value', () {
      // Arrange
      const type = JsonEnum<JsonErrorCode>(values: JsonErrorCode.values);

      // Act
      final fault = _faultOf(() => type.decode(1.5));

      // Assert
      expect(fault, JsonErrorCode.unknownValue);
    });
  });
}
