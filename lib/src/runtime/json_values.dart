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

import 'package:fiber_json/src/runtime/json_exception.dart';
import 'package:fiber_json/src/runtime/json_int_range.dart';
import 'package:fiber_json/src/runtime/json_reading.dart';
import 'package:fiber_json/src/runtime/json_type.dart';

/// A `String`, written as a text.
final class JsonString extends JsonType<String> {
  /// The type of a text.
  const JsonString();

  @override
  String decode(Object? json) => json is String ? json : throw JsonException.wrongType(expected: 'a text', found: json);

  @override
  Object? encode(String value) => value;
}

/// An `int`, written as a number without decimals.
///
/// `3.0` reads as `3`, since JavaScript writes whole numbers that way. A
/// number too large for an `int`, such as `1e20`, is refused rather than
/// cut.
final class JsonInt extends JsonType<int> {
  /// The type of a whole number.
  const JsonInt();

  @override
  int decode(Object? json) => switch (json) {
    int() when isWithin64Bits(json) => json,
    double() when json == json.roundToDouble() && json >= -9223372036854775808.0 && json < 9223372036854775808.0 =>
      json.toInt(),
    _ => throw JsonException.wrongType(expected: 'a whole number', found: json),
  };

  @override
  Object? encode(int value) => value;
}

/// A `double`, written as a number. `3` reads as `3.0`.
///
/// JSON has no `NaN` and no infinity, so writing one throws a
/// [JsonErrorCode.unsupportedValue] that names its key, rather than
/// letting `jsonEncode` fail later without saying which field held it.
final class JsonDouble extends JsonType<double> {
  /// The type of a number with decimals.
  const JsonDouble();

  @override
  double decode(Object? json) => _finite(json).toDouble();

  @override
  Object? encode(double value) =>
      value.isFinite ? value : throw JsonException.unsupported(expected: 'a finite number', found: value);
}

/// A `num`, written as a number. Like [JsonDouble], it refuses to write
/// `NaN` and the infinities.
final class JsonNum extends JsonType<num> {
  /// The type of any number.
  const JsonNum();

  @override
  num decode(Object? json) => _finite(json);

  @override
  Object? encode(num value) =>
      value.isFinite ? value : throw JsonException.unsupported(expected: 'a finite number', found: value);
}

/// [json] when it is a finite number: NaN and the infinities are refused
/// when read, as they are when written, since JSON has no way to write
/// them.
num _finite(Object? json) => switch (json) {
  num() when json.isFinite => json,
  num() => throw JsonException.unsupported(expected: 'a finite number', found: json),
  _ => throw JsonException.wrongType(expected: 'a number', found: json),
};

/// A `bool`, written `true` or `false`.
final class JsonBool extends JsonType<bool> {
  /// The type of a yes or no.
  const JsonBool();

  @override
  bool decode(Object? json) =>
      json is bool ? json : throw JsonException.wrongType(expected: 'true or false', found: json);

  @override
  Object? encode(bool value) => value;
}

/// A `DateTime`, written as a text of ISO 8601: `2026-12-04T09:30:00.000Z`.
///
/// A date with `Z` or an offset reads in UTC, one without reads in the
/// local time, and a date alone, `2026-12-04`, reads at midnight. A day or
/// a time that does not exist, such as `2026-02-30` or `25:00`, is refused
/// rather than moved to the next month or day, and so is an offset past
/// 23 hours or 59 minutes, such as `+24:00` or `+05:60`.
final class JsonDateTime extends JsonType<DateTime> {
  static final _offset = RegExp(r'[T ]\d\d(?::?\d\d(?::?\d\d(?:[.,]\d+)?)?)? ?[+-](\d\d)(?::?(\d\d))?$');
  static final _fields = RegExp(r'^\s*([+-]?\d{4,6})-?(\d\d)-?(\d\d)(?:[T ](\d\d)(?::?(\d\d)(?::?(\d\d))?)?)?');

  /// The type of a date and a time.
  const JsonDateTime();

  @override
  DateTime decode(Object? json) {
    if (json is! String) {
      throw JsonException.wrongType(expected: 'a date written as text', found: json);
    }
    final date = DateTime.tryParse(json);
    if (date == null || !_exists(json) || !_isOffsetValid(json)) {
      throw JsonException(
        code: JsonErrorCode.unknownValue,
        message:
            'expected a date of ISO 8601, such as 2026-12-04T09:30:00Z, '
            'found ${JsonException.describe(json)}',
      );
    }
    return date;
  }

  /// Whether the offset that ends [text], if any, is at most 23 hours and
  /// 59 minutes, which `DateTime.tryParse` does not check.
  static bool _isOffsetValid(String text) {
    final match = _offset.firstMatch(text);
    if (match == null) return true;
    final minutes = match.group(2);
    return int.parse(match.group(1)!) <= 23 && (minutes == null || int.parse(minutes) <= 59);
  }

  static bool _exists(String text) {
    if (text.length < 10 || _at(text: text, index: 4) != 0x2D || _at(text: text, index: 7) != 0x2D)
      return _otherExists(text);
    final isTimeWritten = text.length >= 19 && _at(text: text, index: 13) == 0x3A && _at(text: text, index: 16) == 0x3A;
    if (text.length > 10 && !isTimeWritten) return _otherExists(text);
    return _fieldsExist(
      year: _number(text: text, start: 0, end: 4),
      month: _number(text: text, start: 5, end: 7),
      day: _number(text: text, start: 8, end: 10),
      hour: isTimeWritten ? _number(text: text, start: 11, end: 13) : 0,
      minute: isTimeWritten ? _number(text: text, start: 14, end: 16) : 0,
      second: isTimeWritten ? _number(text: text, start: 17, end: 19) : 0,
    );
  }

  /// Whether the fields of a date, read from a text, exist: a field that
  /// is not digits is -1.
  static bool _fieldsExist({
    required int year,
    required int month,
    required int day,
    required int hour,
    required int minute,
    required int second,
  }) =>
      year >= 0 &&
      month >= 1 &&
      month <= 12 &&
      day >= 1 &&
      day <= DateTime.utc(year, month + 1, 0).day &&
      hour >= 0 &&
      hour < 24 &&
      minute >= 0 &&
      minute < 60 &&
      second >= 0 &&
      second < 60;

  /// Whether the date of [text], in a form other than the usual one, such
  /// as `20261204` or `+010000-01-01`, exists.
  static bool _otherExists(String text) {
    final parts = _fields.firstMatch(text);
    if (parts == null) return false;
    int at(int group) => int.parse(parts[group] ?? '0');
    return _fieldsExist(year: at(1).abs(), month: at(2), day: at(3), hour: at(4), minute: at(5), second: at(6));
  }

  static int _at({required String text, required int index}) => text.codeUnitAt(index);

  static int _number({required String text, required int start, required int end}) {
    var number = 0;
    for (var index = start; index < end; index++) {
      final digit = text.codeUnitAt(index) - 0x30;
      if (digit < 0 || digit > 9) return -1;
      number = number * 10 + digit;
    }
    return number;
  }

  @override
  Object? encode(DateTime value) => value.toIso8601String();
}

/// A `Duration`, written as a whole number of microseconds.
final class JsonDuration extends JsonType<Duration> {
  /// The type of a duration.
  const JsonDuration();

  @override
  Duration decode(Object? json) => Duration(microseconds: const JsonInt().decode(json));

  @override
  Object? encode(Duration value) => value.inMicroseconds;
}

/// A `Uri`, written as a text.
final class JsonUri extends JsonType<Uri> {
  /// The type of a link.
  const JsonUri();

  @override
  Uri decode(Object? json) =>
      Uri.tryParse(const JsonString().decode(json)) ??
      (throw JsonException(
        code: JsonErrorCode.unknownValue,
        message: 'expected a link, found ${JsonException.describe(json)}',
      ));

  @override
  Object? encode(Uri value) => value.toString();
}

/// A `BigInt`, written as a text of digits, since a number of JSON loses
/// the digits past the 53rd bit. A whole number reads too, but a number
/// with decimals such as `1e30` is refused: its digits are already lost.
/// Spaces, a `+` or a `0x` are refused.
///
/// A text of more than [maxDigits] characters is refused before it is
/// parsed: parsing takes a time that grows with the square of the length,
/// so a payload of a million digits would hold the isolate for seconds.
final class JsonBigInt extends JsonType<BigInt> {
  /// The longest text read, sign included: 10 000 characters, a number far
  /// beyond any id or amount, which parses in well under a millisecond.
  static const int maxDigits = 10000;

  /// The type of a whole number of any size.
  const JsonBigInt();

  @override
  BigInt decode(Object? json) => switch (json) {
    int() when isWithin64Bits(json) => BigInt.from(json),
    String() when json.length > maxDigits => throw JsonException(
      code: JsonErrorCode.unknownValue,
      message: 'expected a whole number of at most $maxDigits characters, found a text of ${json.length}',
    ),
    String() =>
      (_bigDigits.hasMatch(json) ? BigInt.tryParse(json) : null) ??
          (throw JsonException(
            code: JsonErrorCode.unknownValue,
            message:
                'expected a whole number written as text, found '
                '${JsonException.describe(json)}',
          )),
    _ => throw JsonException.wrongType(expected: 'a whole number written as text', found: json),
  };

  @override
  Object? encode(BigInt value) => value.toString();
}

final _bigDigits = RegExp(r'^-?[0-9]+$');

/// An `Object?` or a `dynamic`, read as a value of JSON.
///
/// Reading takes `null`, a `bool`, a `String`, a finite number, a `List`
/// and a `Map` with keys of text, at most `Json.maxDepth` levels deep, and
/// keeps an unmodifiable copy, so that a change to the decoded map does not
/// reach the model. Anything else throws a [JsonErrorCode.wrongType] or a
/// [JsonErrorCode.unsupportedValue] with its path.
///
/// Writing checks the value through its lists and maps, so that `toJson`
/// gives only what `jsonEncode` takes. An object with a `toJson()` is
/// written by `jsonEncode`, which calls it. Anything else, such as a
/// `DateTime` or a `Set`, throws a [JsonErrorCode.unsupportedValue] with
/// its path: `extra.dates[0]: expected a value of JSON, found a DateTime`.
final class JsonAny extends JsonType<Object?> {
  /// The type of any value of JSON.
  const JsonAny();

  @override
  bool get isNullAccepted => true;

  @override
  Object? decode(Object? json) => switch (json) {
    null || bool() || String() => json,
    num() => _finite(json),
    List<Object?>() => _decodeList(json),
    Map<Object?, Object?>() => _decodeMap(jsonObjectOf(json)),
    _ => throw JsonException.wrongType(expected: 'a value of JSON', found: json),
  };

  List<Object?> _decodeList(List<Object?> list) {
    final depth = jsonDepth;
    jsonDepth = enterJsonLevel(depth);
    var index = 0;
    try {
      final copy = <Object?>[];
      for (; index < list.length; index++) {
        copy.add(decode(list[index]));
      }
      return List<Object?>.unmodifiable(copy);
    } on Object catch (error, stack) {
      Error.throwWithStackTrace(jsonFaultOf(error: error, stack: stack).atIndex(index), stack);
    } finally {
      jsonDepth = depth;
    }
  }

  Map<String, Object?> _decodeMap(Map<String, Object?> map) {
    final depth = jsonDepth;
    jsonDepth = enterJsonLevel(depth);
    String? name;
    try {
      final copy = <String, Object?>{};
      for (final MapEntry(:key, :value) in map.entries) {
        name = key;
        copy[key] = decode(value);
      }
      return Map<String, Object?>.unmodifiable(copy);
    } on Object catch (error, stack) {
      final fault = jsonFaultOf(error: error, stack: stack);
      Error.throwWithStackTrace(name == null ? fault : fault.atKey(name), stack);
    } finally {
      jsonDepth = depth;
    }
  }

  @override
  Object? encode(Object? value) => switch (value) {
    null || bool() || String() => value,
    num() when !value.isFinite => throw JsonException.unsupported(expected: 'a finite number', found: value),
    num() => value,
    List<Object?>() => _encodeList(value),
    Map<Object?, Object?>() => _encodeMap(value),
    _ => _encodeObject(value),
  };

  /// [list] when its values are all of JSON, a copy with the values that
  /// were written by their `toJson` otherwise.
  List<Object?> _encodeList(List<Object?> list) {
    final depth = jsonDepth;
    jsonDepth = enterJsonLevel(depth);
    var index = 0;
    try {
      List<Object?>? copy;
      for (; index < list.length; index++) {
        final item = list[index];
        final json = encode(item);
        if (!identical(json, item)) {
          (copy ??= List<Object?>.of(list))[index] = json;
        }
      }
      return copy ?? list;
    } on Object catch (error, stack) {
      Error.throwWithStackTrace(jsonFaultOf(error: error, stack: stack).atIndex(index), stack);
    } finally {
      jsonDepth = depth;
    }
  }

  /// [map] when its keys are texts and its values are all of JSON, a copy
  /// with the values that were written by their `toJson` otherwise.
  Map<Object?, Object?> _encodeMap(Map<Object?, Object?> map) {
    final depth = jsonDepth;
    jsonDepth = enterJsonLevel(depth);
    String? name;
    try {
      Map<Object?, Object?>? copy;
      for (final MapEntry(:key, :value) in map.entries) {
        name = null;
        if (key is! String) {
          throw JsonException.unsupported(expected: 'an object with keys of text', found: map);
        }
        name = key;
        final json = encode(value);
        if (!identical(json, value)) {
          (copy ??= Map<Object?, Object?>.of(map))[key] = json;
        }
      }
      return copy ?? map;
    } on Object catch (error, stack) {
      final fault = jsonFaultOf(error: error, stack: stack);
      Error.throwWithStackTrace(name == null ? fault : fault.atKey(name), stack);
    } finally {
      jsonDepth = depth;
    }
  }

  /// What the `toJson()` of [value] writes, read back from `jsonEncode`,
  /// which calls it, then checked as any value.
  Object? _encodeObject(Object value) {
    final depth = jsonDepth;
    jsonDepth = enterJsonLevel(depth);
    try {
      final String text;
      try {
        text = jsonEncode(value);
      } on Object catch (error, stack) {
        if (error is! JsonUnsupportedObjectError) rethrow;
        var unsupported = error;
        for (var inner = error.cause; inner is JsonUnsupportedObjectError; inner = inner.cause) {
          unsupported = inner;
        }
        final cause = unsupported.cause;
        if (cause != null && (cause is! NoSuchMethodError || _hasToJson(unsupported.unsupportedObject))) {
          Error.throwWithStackTrace(cause, stack);
        }
        throw JsonException.unsupported(expected: 'a value of JSON', found: unsupported.unsupportedObject);
      }
      return encode(jsonDecode(text));
    } finally {
      jsonDepth = depth;
    }
  }

  /// Whether [value] has a `toJson`, read without calling it: a
  /// `NoSuchMethodError` thrown from inside a `toJson` is a fault of that
  /// `toJson`, not the lack of one.
  static bool _hasToJson(Object? value) {
    try {
      final Object? member = (value as dynamic).toJson;
      return member != null;
    } on Object catch (error) {
      if (error is NoSuchMethodError) return false;
      rethrow;
    }
  }
}

/// A type of [inner] that may be `null`, or missing from its object.
final class JsonNullable<T> extends JsonType<T?> {
  /// The type of the values of [inner] when there is one.
  final JsonType<T> inner;

  /// [inner], or `null`.
  const JsonNullable(this.inner);

  @override
  bool get isNullAccepted => true;

  @override
  T? decode(Object? json) => json == null ? null : inner.decode(json);

  @override
  Object? encode(T? value) => value == null ? null : inner.encode(value);
}
