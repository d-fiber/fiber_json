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

/// What did not fit, when a JSON value is read into a model or a model is
/// written as JSON.
enum JsonErrorCode {
  /// A key the model needs is not in the object.
  missingKey,

  /// A value is not of the type the model holds, such as a number where a
  /// text is expected, or a list where an object is.
  wrongType,

  /// A text or a number names no value of an enum or no case of a
  /// `@JsonUnion`, or is not a date, a link or a number written as text.
  unknownValue,

  /// The value has the right type, but the model refused it: an assertion
  /// of its constructor failed, a hand-written `fromJson` or `toJson`, or
  /// a `JsonType` threw. [JsonException.cause] holds what was thrown.
  invalidValue,

  /// `toJson` met a value that JSON cannot write: `NaN` or an infinity, or
  /// a value of an `Object?` field that is not one of JSON, such as a
  /// `DateTime`.
  unsupportedValue,

  /// The objects and the lists nest deeper than `Json.maxDepth`: a
  /// payload crafted to exhaust the stack when read, a cycle of objects
  /// when written.
  tooDeep,
}

/// A JSON value that does not fit its model, thrown by the `fromJson` the
/// builder writes, or a model that JSON cannot write, thrown by its
/// `toJson`.
///
/// It names the key at fault from the object that was read or written, so
/// a response of a server that changed shows where it differs:
///
/// ```dart
/// try {
///   final page = TaskPage.fromJson(json);
/// } on JsonException catch (error) {
///   error.code; // JsonErrorCode.wrongType
///   error.where; // tasks[2].due_at
///   error.message; // expected a date written as text, found 42 (int)
/// }
/// ```
final class JsonException implements Exception {
  /// What did not fit.
  final JsonErrorCode code;

  /// What was expected and what was found.
  final String message;

  /// The keys and the indexes from the object that was read or written to
  /// the value at fault: `[tasks, [2], due_at]`. Empty when that object is
  /// itself at fault, such as a list given to `Task.fromJson`.
  final List<String> path;

  /// What a hand-written `fromJson`, a `JsonType` or a constructor threw,
  /// for a fault [JsonErrorCode.invalidValue].
  final Object? cause;

  /// The control characters: C0, `DEL` and C1.
  static final RegExp _controls = RegExp(r'[\x00-\x1f\x7f-\x9f]');

  /// The segments of a long [path] that [toString] shows at each end, so
  /// that the path of a JSON nested 500 levels deep stays readable.
  static const _shownSegments = 8;

  /// The fault [code], explained by [message], at [path].
  const JsonException({required this.code, required this.message, this.path = const <String>[], this.cause});

  /// The fault of a value that a hand-written `fromJson`, a `JsonType` or
  /// a constructor refused by throwing [cause].
  factory JsonException.invalid(Object cause) {
    final text = '$cause';
    return JsonException(
      code: JsonErrorCode.invalidValue,
      message: _cut(text: text, length: 200),
      cause: cause,
    );
  }

  /// The fault of a value that is not a [expected], such as `a text`.
  factory JsonException.wrongType({required String expected, required Object? found}) =>
      JsonException(code: JsonErrorCode.wrongType, message: 'expected $expected, found ${describe(found)}');

  /// The fault of a value that `toJson` met and JSON cannot write, such as
  /// `NaN` where [expected] is `a finite number`.
  factory JsonException.unsupported({required String expected, required Object? found}) =>
      JsonException(code: JsonErrorCode.unsupportedValue, message: 'expected $expected, found ${describe(found)}');

  /// The same fault, seen from the object or the list that holds the value:
  /// [segment] is a key, or an index written `[2]`.
  JsonException inside(String segment) =>
      JsonException(code: code, message: message, path: <String>[segment, ...path], cause: cause);

  /// The same fault, seen from the object that holds the value at [key].
  ///
  /// A key that [where] could not tell from a path, such as `a.b` or `[0]`,
  /// is written in brackets and quotes: `["a.b"]`.
  JsonException atKey(String key) =>
      inside(key.isEmpty || key.contains(RegExp(r'[.\[\]"\s\x00-\x1f\x7f-\x9f]')) ? '[${_escaped(key)}]' : key);

  /// The same fault, seen from the list that holds the value at [index].
  JsonException atIndex(int index) => inside('[$index]');

  /// The [path] as it is written in Dart and JavaScript: `tasks[2].due_at`,
  /// or `$` when the object that was read or written is itself at fault.
  String get where => path.isEmpty ? r'$' : _written(path);

  static String _written(Iterable<String> segments) {
    final text = StringBuffer();
    for (final segment in segments) {
      if (text.isNotEmpty && !segment.startsWith('[')) text.write('.');
      text.write(segment);
    }
    return text.toString();
  }

  /// A short description of [value] for a message: `42 (int)`, `null`, or
  /// the type of a list or an object.
  static String describe(Object? value) => switch (value) {
    null => 'null',
    String() => '${_quoted(_cut(text: value, length: 40))} (String)',
    num() || bool() => '$value (${value.runtimeType})',
    List() => 'a list',
    Map<String, Object?>() => 'an object',
    Map() => 'a map with keys of ${value.keys.take(20).map((key) => key.runtimeType).toSet().join(', ')}',
    _ => 'a ${value.runtimeType}',
  };

  @override
  String toString() {
    final at = path.length <= _shownSegments * 2
        ? where
        : '${_written(path.take(_shownSegments))} ... '
              '${path.length - _shownSegments * 2} more ... '
              '${_written(path.skip(path.length - _shownSegments))}';
    return 'JsonException(${code.name}) at $at: $message.';
  }

  /// The first [length] code units of [text], one less when the cut would
  /// split a surrogate pair, and `...` after them when [text] is longer.
  static String _cut({required String text, required int length}) {
    if (text.length <= length) return text;
    final end = _isHighSurrogate(text.codeUnitAt(length - 1)) ? length - 1 : length;
    return '${text.substring(0, end)}...';
  }

  static bool _isHighSurrogate(int unit) => unit >= 0xD800 && unit <= 0xDBFF;

  /// [text] in double quotes, as it is written in a log: unchanged when it
  /// has no control character, or else written as JSON writes a text, with
  /// `DEL` and the C1 characters escaped as well, so that a value cannot
  /// write a line break or an escape of the terminal in a log.
  static String _quoted(String text) => text.contains(_controls) ? _escaped(text) : '"$text"';

  /// [text] written as JSON writes a text, with `DEL` and the C1
  /// characters escaped as well.
  static String _escaped(String text) => jsonEncode(text).replaceAllMapped(
    RegExp(r'[\x7f-\x9f]'),
    (match) =>
        r'\u'
        '${match[0]!.codeUnitAt(0).toRadixString(16).padLeft(4, '0')}',
  );
}
