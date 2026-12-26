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

/// The analyzer resolves each model, which takes long on a busy machine.
@Timeout(Duration(minutes: 2))
@TestOn('vm')
library;

import 'package:fiber_json/src/annotation/json.dart';
import 'package:fiber_json/src/builder/read/json_names.dart';
import 'package:test/test.dart';

import '../support/json_fixture.dart';

void main() {
  late JsonFixture fixture;

  setUpAll(() => fixture = JsonFixture.create());
  tearDownAll(() => fixture.dispose());

  final refusals = <String, String>{
    '''
enum Status {
  @JsonValue('a')
  @JsonValue('b')
  active,
  closed,
}

@Json()
final class Ticket {
  final Status status;

  const Ticket({required this.status});
}
''':
        'Status.active has two @JsonValue',
    'a missing part': 'add part',
    '''
final class Money {
  const Money();
}

@Json()
final class Price {
  final Money amount;

  const Price({required this.amount});
}
''':
        'has no fromJson and toJson',
    '''
@Json()
final class Item {
  final Object value;

  const Item({required this.value});
}
''':
        'declare it Object?',
    '''
@Json()
final class Item {
  final String id;

  const Item({required this.id, required String other});
}
''':
        'matches no public field',
    '''
@Json()
final class Item {
  @JsonIgnore()
  final bool selected;

  const Item({required this.selected});
}
''':
        'make its parameter optional, with a default',
    '''
@Json()
final class Item {
  final String id;

  const Item._(this.id);
}
''':
        'no public unnamed constructor',
    '''
@Json()
final class Page<T> {
  final List<T> items;

  const Page({required this.items});
}
''':
        'is generic',
    '''
@Json()
final class Item {
  final Map<Item, int> counts;

  const Item({required this.counts});
}
''':
        'use String, int or an enum as the key',
    '''
enum Level {
  @JsonValue(1)
  low,
}

@Json()
final class Item {
  final Map<Level, int> counts;

  const Item({required this.counts});
}
''':
        'give the values of Level a @JsonValue of text',
    '''
@Json()
abstract class Item {
  final String id;

  const Item(this.id);
}
''':
        'is abstract',
    '''
@Json()
sealed class Shape {
  const Shape();
}
''':
        'is abstract',
    '''
@Json()
extension type const Id(String value) {}
''':
        'annotates a class, and Id is not one',
    '''
@Json()
enum Level { low }
''':
        'annotates a class, and Level is not one',
    '''
final class Inner {
  const Inner();

  Map<String, Object?> toJson() => <String, Object?>{};
}

@Json()
final class Outer {
  final Inner inner;

  const Outer(this.inner);
}
''':
        'Inner has no fromJson, which the fromJson of the model calls',
    '''
final class Inner {
  const Inner();

  factory Inner.fromJson(Map<String, Object?> json) => const Inner();
}

@Json()
final class Outer {
  final List<Inner> inners;

  const Outer(this.inners);
}
''':
        'Inner has no toJson, which the toJson of the model calls',
    '''
final class Inner {
  const Inner();

  factory Inner.fromJson(Map<String, Object?> json) => const Inner();

  String toJson() => 'inner';
}

@Json()
final class Outer {
  final Inner inner;

  const Outer(this.inner);
}
''':
        'Inner.toJson returns String, not a Map<String, Object?>',
    '''
final class Inner {
  const Inner();

  factory Inner.fromJson(Map<String, Object?> json) => const Inner();

  dynamic toJson() => <String, Object?>{};
}

@Json()
final class Outer {
  final Inner inner;

  const Outer(this.inner);
}
''':
        'Inner.toJson returns dynamic',
    '''
final class Inner {
  const Inner();

  factory Inner.fromJson(Map<String, Object?> json) => const Inner();

  Map<String, Object?> toJson(bool short) => <String, Object?>{};
}

@Json()
final class Outer {
  final Inner inner;

  const Outer(this.inner);
}
''':
        'Inner.toJson takes arguments',
    '''
final class Inner {
  const Inner();

  factory Inner.fromJson(String json) => const Inner();

  Map<String, Object?> toJson() => <String, Object?>{};
}

@Json()
final class Outer {
  final Inner inner;

  const Outer(this.inner);
}
''':
        'Inner.fromJson does not create Inner from a Map<String, Object?> alone',
    '''
final class Inner {
  const Inner();

  factory Inner.fromJson(Map<String, Object?> json, {required bool strict}) =>
      const Inner();

  Map<String, Object?> toJson() => <String, Object?>{};
}

@Json()
final class Outer {
  final Inner inner;

  const Outer(this.inner);
}
''':
        'Inner.fromJson does not create Inner from a Map<String, Object?> alone',
    '''
final class Inner {
  const Inner();

  Map<String, Object?> fromJson(Map<String, Object?> json) => json;

  Map<String, Object?> toJson() => <String, Object?>{};
}

@Json()
final class Outer {
  final Inner inner;

  const Outer(this.inner);
}
''':
        'Inner has no fromJson',
    '''
extension type const Id(String value) {}

@Json()
final class Outer {
  final Id id;

  const Outer(this.id);
}
''':
        'Id has no fromJson and toJson',
    '''
@Json(rename: JsonRename.snake)
final class Outer {
  final int aB;
  final int a_b;

  const Outer(this.aB, this.a_b);
}
''':
        'The fields aB and a_b of Outer are both written at the key "a_b"',
    '''
@Json()
final class Outer {
  @JsonName('b')
  final int a;
  final int b;

  const Outer(this.a, this.b);
}
''':
        'The fields a and b of Outer are both written at the key "b"',
    '''
final class CentsJson extends JsonType<int> {
  const CentsJson();

  @override
  int decode(Object? json) => 0;

  @override
  Object? encode(int value) => value;
}

@Json()
final class Outer {
  @CentsJson()
  final String name;

  const Outer(this.name);
}
''':
        '@CentsJson() writes int, and String holds none',
    '''
final class CentsJson extends JsonType<int?> {
  const CentsJson();

  @override
  int? decode(Object? json) => 0;

  @override
  Object? encode(int? value) => value;
}

@Json()
final class Outer {
  @CentsJson()
  final int? cents;

  const Outer(this.cents);
}
''':
        'write it for int, and the builder adds null',
    '''
final class CentsJson extends JsonType<int> {
  const CentsJson();

  @override
  int decode(Object? json) => 0;

  @override
  Object? encode(int value) => value;
}

final class EurosJson extends JsonType<int> {
  const EurosJson();

  @override
  int decode(Object? json) => 0;

  @override
  Object? encode(int value) => value;
}

@Json()
final class Outer {
  @CentsJson()
  @EurosJson()
  final int cents;

  const Outer(this.cents);
}
''':
        'both write int: keep one',
    '''
enum Level {
  @JsonValue('high')
  low,
  high,
}

@Json()
final class Outer {
  final Level level;

  const Outer(this.level);
}
''':
        'Level.low and Level.high are both written "high"',
    '''
enum Level {
  @JsonValue(1)
  low,
  @JsonValue(1)
  high,
}

@Json()
final class Outer {
  final List<Level> levels;

  const Outer(this.levels);
}
''':
        'Level.low and Level.high are both written 1',
    '''
@Json()
final class Outer {
  final Iterable<int> values;

  const Outer(this.values);
}
''':
        'declare a List or a Set',
    '''
@Json()
final class Outer {
  final (int, int) pair;

  const Outer(this.pair);
}
''':
        'is not a type of JSON',
    '''
@Json()
final class Outer {
  final void Function() callback;

  const Outer(this.callback);
}
''':
        'is not a type of JSON',
    '''
@Json()
final class Outer {
  final Future<int> later;

  const Outer(this.later);
}
''':
        'Future<int> is generic',
    '''
@Json()
final class Outer {
  final int _secret;

  int get secret => _secret;

  const Outer({required int secret}) : _secret = secret;
}
''':
        'The parameter secret of Outer matches no public field',
    '''
@Json()
final class Outer {
  final int id;

  const Outer.create(this.id);
}
''':
        'no public unnamed constructor',
    '''
@JsonUnion()
abstract class Shape {
  const Shape();
}
''':
        '@JsonUnion annotates a sealed class, and Shape is not one',
    '''
@JsonUnion()
sealed class Shape {
  const Shape();
}

@Json()
final class Circle extends Shape {
  const Circle();
}

@Json()
@JsonTag('Circle')
final class Round extends Shape {
  const Round();
}
''':
        'Circle and Round are both tagged "Circle" in the union Shape',
    '''
@JsonUnion(key: 'kind')
sealed class Shape {
  const Shape();
}

@Json()
final class Circle extends Shape {
  final String kind;

  const Circle(this.kind);
}
''':
        'The field kind of Circle is written at "kind", the key of the tag of '
        'the union Shape',
    '''
@JsonUnion(fallback: Other)
sealed class Shape {
  const Shape();
}

@Json()
final class Other extends Shape {
  @JsonName('type')
  final int code;

  const Other(this.code);
}
''':
        'Only the fallback of the union may keep the tag it was read with, in a '
        'String field',
    '''
@JsonUnion()
sealed class Shape {
  const Shape();
}

final class Circle extends Shape {
  const Circle();
}
''':
        'Circle is a case of the union Shape: annotate it with @Json()',
    '''
@JsonUnion(fallback: Square)
sealed class Shape {
  const Shape();
}

@Json()
final class Circle extends Shape {
  const Circle();
}

@Json()
final class Square {
  const Square();
}
''':
        'The fallback Square of the union Shape is not one of its cases',
    '''
@JsonUnion()
sealed class Shape {
  const Shape();
}
''':
        'The union Shape has no case',
    '''
@Json()
@JsonUnion()
sealed class Shape {
  const Shape();
}
''':
        'Shape has both @Json and @JsonUnion',
    '''
@JsonUnion()
sealed class Shape {
  const Shape();
}

@Json(isDecoding: false)
final class Circle extends Shape {
  const Circle();
}
''':
        'Circle is a case of the union Shape, which reads and writes it',
    '''
@Json()
@JsonTag('circle')
final class Circle {
  const Circle();
}
''':
        '@JsonTag tags a case of a @JsonUnion, and Circle extends none',
    '''
enum Level {
  @JsonFallback()
  low,
  @JsonFallback()
  high,
}

@Json()
final class Item {
  final Level level;

  const Item(this.level);
}
''':
        'Level.low and Level.high are both @JsonFallback',
    '''
enum Level {
  low,
  @JsonFallback(Level.low)
  high,
}

@Json()
final class Item {
  final Level level;

  const Item(this.level);
}
''':
        'takes no value on an enum value',
    '''
enum Level { low, high }

@Json()
final class Item {
  @JsonFallback()
  final Level level;

  const Item(this.level);
}
''':
        '@JsonFallback on a field gives the value unknown ones read as',
    '''
enum Level { low, high }

enum Mood { calm }

@Json()
final class Item {
  @JsonFallback(Mood.calm)
  final Map<Mood, Level> levels;

  const Item(this.levels);
}
''':
        '@JsonFallback(Mood.calm) gives a value of Mood, and Map<Mood, Level> '
        'reads none but as the key of a map',
  };

  for (final MapEntry(key: body, value: message) in refusals.entries) {
    test('refuses ${body.split('\n').first}… with "$message"', () async {
      // Act
      final outcome = body == 'a missing part'
          ? await fixture.build(body: '@Json()\nfinal class Item {\n  const Item();\n}', isPartWritten: false)
          : await fixture.build(body: body);

      // Assert
      expect(outcome, contains(message));
    });
  }

  test('refuses a type from a library the model does not import', () async {
    // Act
    final outcome = await fixture.compile(
      body: '''
@Json()
final class Outer extends Base {
  const Outer(super.hidden);
}''',
      imports: "import 'package:app/base.dart';",
      files: <String, String>{
        'base.dart':
            "import 'package:app/hidden.dart';\n\n"
            'class Base {\n  final Hidden hidden;\n\n  const Base(this.hidden);\n}\n',
        'hidden.dart':
            'final class Hidden {\n  const Hidden();\n\n'
            '  factory Hidden.fromJson(Map<String, Object?> json) => const Hidden();\n\n'
            '  Map<String, Object?> toJson() => <String, Object?>{};\n}\n',
      },
    );

    // Assert
    expect(
      outcome.refusal,
      contains(
        'Hidden comes from package:app/hidden.dart, which the file of the '
        'model does not import',
      ),
    );
  });

  test('refuses a part of another name', () async {
    // Act
    final outcome = await fixture.compile(
      body: "part 'models.g.dart';\n\n@Json()\nfinal class Outer {\n  const Outer();\n}",
      isPartWritten: false,
    );

    // Assert
    expect(outcome.refusal, contains(".dart holds the @Json model Outer: add part 'gen/json/model"));
  });

  test('refuses a part next to the file, where it was before', () async {
    // Act
    final outcome = await fixture.compile(
      body: "part 'task.g.dart';\n\n@Json()\nfinal class Task {\n  const Task();\n}",
      name: 'src/orders/task',
      isPartWritten: false,
    );

    // Assert
    expect(
      outcome.refusal,
      "task.dart declares part 'task.g.dart', next to it, where the builder "
      'wrote the code of its models before it moved under gen/json/: '
      "replace it with part '../../gen/json/src/orders/task.g.dart'; and "
      'delete task.g.dart.',
    );
  });

  test('refuses a model without part with the path of its part', () async {
    // Act
    final outcome = await fixture.compile(
      body: '@Json()\nfinal class Task {\n  const Task();\n}',
      name: 'src/orders/task',
      isPartWritten: false,
    );

    // Assert
    expect(outcome.refusal, contains("add part '../../gen/json/src/orders/task.g.dart';"));
  });

  test('refuses a library that hides JsonType from fiber_json', () async {
    // Act
    final outcome = await fixture.compile(
      body: '@Json()\nfinal class Outer {\n  const Outer();\n}',
      jsonImport: "import 'package:fiber_json/fiber_json.dart' show Json;",
    );

    // Assert
    expect(outcome.refusal, contains('imports fiber_json without JsonType'));
  });

  test('the analyzer flags @Json on a function, the builder skips it', () async {
    // Act
    final outcome = await fixture.compile(
      body: "@Json()\nvoid run() {}\n\n@JsonName('x')\nfinal int count = 0;",
      isPartWritten: false,
    );

    // Assert
    expect(outcome.part, isNull);
    expect(outcome.refusal, isNull);
    expect(outcome.problems, <Matcher>[
      contains('can only be used on classes'),
      contains('can only be used on fields'),
    ]);
  });

  test('a library without @Json gets no part', () async {
    // Act
    final outcome = await fixture.build(body: 'final class Item {}', isPartWritten: false);

    // Assert
    expect(outcome, 'no part');
  });

  test('renames the keys', () {
    // Assert
    String key(JsonRename rename) => renamedKey(field: 'httpURLValue2', rename: rename);
    expect(key(JsonRename.none), 'httpURLValue2');
    expect(key(JsonRename.snake), 'http_url_value2');
    expect(key(JsonRename.screamingSnake), 'HTTP_URL_VALUE2');
    expect(key(JsonRename.kebab), 'http-url-value2');
    expect(key(JsonRename.pascal), 'HttpUrlValue2');
  });
}
