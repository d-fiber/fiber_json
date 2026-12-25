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

import 'package:fiber_json/src/runtime/json_exception.dart';
import 'package:fiber_json/src/runtime/json_int_range.dart';
import 'package:fiber_json/src/runtime/json_reading.dart';
import 'package:fiber_json/src/runtime/json_type.dart';

/// A `List`, written as a list of the values of [item].
final class JsonList<T> extends JsonType<List<T>> {
  /// The type of each value of the list.
  final JsonType<T> item;

  /// A list of [item].
  const JsonList(this.item);

  @override
  List<T> decode(Object? json) {
    if (json is! List<Object?>) {
      throw JsonException.wrongType(expected: 'a list', found: json);
    }
    final depth = jsonDepth;
    jsonDepth = enterJsonLevel(depth);
    try {
      return List<T>.unmodifiable(<T>[
        for (var index = 0; index < json.length; index++) _decodeAt(index: index, value: json[index]),
      ]);
    } finally {
      jsonDepth = depth;
    }
  }

  T _decodeAt({required int index, required Object? value}) {
    try {
      return item.decode(value);
    } on Object catch (error, stack) {
      throwInside(error: error, stack: stack, inside: (fault) => fault.atIndex(index));
    }
  }

  @override
  Object? encode(List<T> value) {
    final depth = jsonDepth;
    jsonDepth = enterJsonLevel(depth);
    var index = 0;
    try {
      final json = List<Object?>.filled(value.length, null, growable: true);
      for (; index < json.length; index++) {
        json[index] = item.encode(value[index]);
      }
      return json;
    } on Object catch (error, stack) {
      Error.throwWithStackTrace(jsonFaultOf(error: error, stack: stack).atIndex(index), stack);
    } finally {
      jsonDepth = depth;
    }
  }
}

/// The values of a set, each written by [item], with the index of the one
/// at fault.
List<Object?> _encodeAll<T>({required JsonType<T> item, required Iterable<T> values}) {
  final depth = jsonDepth;
  jsonDepth = enterJsonLevel(depth);
  var index = 0;
  try {
    final json = <Object?>[];
    for (final value in values) {
      json.add(item.encode(value));
      index++;
    }
    return json;
  } on Object catch (error, stack) {
    Error.throwWithStackTrace(jsonFaultOf(error: error, stack: stack).atIndex(index), stack);
  } finally {
    jsonDepth = depth;
  }
}

/// A `Set`, written as a list of the values of [item]. A value written
/// twice in the list is read once.
final class JsonSet<T> extends JsonType<Set<T>> {
  /// The type of each value of the set.
  final JsonType<T> item;

  /// A set of [item].
  const JsonSet(this.item);

  @override
  Set<T> decode(Object? json) => Set<T>.unmodifiable(JsonList<T>(item).decode(json));

  @override
  Object? encode(Set<T> value) => _encodeAll(item: item, values: value);
}

/// A `Map`, written as an object: its keys are texts written by [key], its
/// values are written by [value].
final class JsonMap<K, V> extends JsonType<Map<K, V>> {
  /// The type of the keys, which writes each one as a text: `JsonString`,
  /// `JsonIntKey` or a `JsonEnum` of texts.
  final JsonType<K> key;

  /// The type of the values.
  final JsonType<V> value;

  /// An object with keys of [key] and values of [value].
  const JsonMap({required this.key, required this.value});

  /// Two keys of the object that read as the same key, such as `"1"` and
  /// `"01"` for an `int`, are a [JsonErrorCode.unknownValue].
  @override
  Map<K, V> decode(Object? json) {
    final object = jsonObjectOf(json);
    final depth = jsonDepth;
    jsonDepth = enterJsonLevel(depth);
    try {
      final names = <K, String>{};
      final map = <K, V>{};
      for (final MapEntry(key: name, value: entry) in object.entries) {
        final decoded = _decodeKey(name);
        final twin = names[decoded];
        if (twin != null) {
          throw JsonException(
            code: JsonErrorCode.unknownValue,
            message: 'the keys "$twin" and "$name" are the same key',
          ).atKey(name);
        }
        names[decoded] = name;
        map[decoded] = _decodeValue(name: name, entry: entry);
      }
      return Map<K, V>.unmodifiable(map);
    } finally {
      jsonDepth = depth;
    }
  }

  K _decodeKey(String name) {
    try {
      return key.decode(name);
    } on Object catch (error, stack) {
      throwInside(error: error, stack: stack, inside: (fault) => fault.atKey(name));
    }
  }

  V _decodeValue({required String name, required Object? entry}) {
    try {
      return value.decode(entry);
    } on Object catch (error, stack) {
      throwInside(error: error, stack: stack, inside: (fault) => fault.atKey(name));
    }
  }

  @override
  Object? encode(Map<K, V> value) {
    final depth = jsonDepth;
    jsonDepth = enterJsonLevel(depth);
    String? name;
    try {
      final json = <String, Object?>{};
      for (final MapEntry(key: key, value: entry) in value.entries) {
        name = null;
        final written = '${this.key.encode(key)}';
        name = written;
        json[written] = this.value.encode(entry);
      }
      return json;
    } on Object catch (error, stack) {
      final fault = jsonFaultOf(error: error, stack: stack);
      Error.throwWithStackTrace(name == null ? fault : fault.atKey(name), stack);
    } finally {
      jsonDepth = depth;
    }
  }
}

/// An `int` key of a [JsonMap], written as a text of digits, with a `-`
/// before when it is negative: `"42"`, `"-1"`, as `encode` writes it.
/// Spaces, a `+`, a `0x`, leading zeros and `-0` are refused, so that a key
/// is written back as it was read, and so is a number that an `int` cannot
/// hold exactly, such as one past 2^53 on the web, rather than read as
/// another key.
final class JsonIntKey extends JsonType<int> {
  /// The type of a whole number used as a key.
  const JsonIntKey();

  @override
  int decode(Object? json) => switch (json) {
    String() => switch (_digits.hasMatch(json) ? int.tryParse(json) : null) {
      final int key when isWithin64Bits(key) && _isExact(key: key, text: json) => key,
      _ => throw JsonException(
        code: JsonErrorCode.unknownValue,
        message: 'expected a key of digits, found ${JsonException.describe(json)}',
      ),
    },
    _ => throw JsonException.wrongType(expected: 'a key of digits', found: json),
  };

  @override
  Object? encode(int value) => '$value';
}

final _digits = RegExp(r'^(0|-?[1-9][0-9]*)$');

/// Whether [key] holds the number that [text] writes: on the web, a number
/// past 2^53 parses to the nearest one a double holds.
bool _isExact({required int key, required String text}) {
  final isNegative = text.startsWith('-');
  var start = isNegative ? 1 : 0;
  while (start < text.length - 1 && text.codeUnitAt(start) == 0x30) {
    start++;
  }
  final digits = text.substring(start);
  return '$key' == (isNegative && digits != '0' ? '-$digits' : digits);
}
