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

import 'dart:convert';

import 'package:test/test.dart';

import '../support/json_fixture.dart';

/// The same class in another file or another package.
const _other = '''
enum Kind { a, b }

final class Other {
  const Other();

  factory Other.fromJson(Map<String, Object?> json) => const Other();

  Map<String, Object?> toJson() => <String, Object?>{};
}
''';

/// The name of the first class of [body], its model.
String _modelOf(String body) => RegExp(r'final class (\w+)').firstMatch(body)![1]!;

/// The functions of a library that call the `fromJson` of each model of
/// [reads] and the `toJson` of each model of [writes], which the part then
/// writes, and nothing else.
String _calls({required List<String> reads, required List<String> writes}) => <String>[
  for (final model in reads) 'Object? read$model(Object? json) => _\$${model}FromJson(json);',
  for (final model in writes) 'Map<String, Object?> write$model($model value) => _\$${model}ToJson(value);',
].join('\n');

void main() {
  late JsonFixture fixture;

  setUpAll(() => fixture = JsonFixture.create());
  tearDownAll(() => fixture.dispose());

  Future<JsonBuildOutcome> compiles({
    required String body,
    List<String> reads = const <String>['Outer'],
    List<String> writes = const <String>['Outer'],
    String imports = '',
    String jsonImport = "import 'package:fiber_json/fiber_json.dart';",
  }) async {
    final outcome = await fixture.compile(
      body: '$body\n${_calls(reads: reads, writes: writes)}',
      imports: imports,
      jsonImport: jsonImport,
      files: <String, String>{'other.dart': _other, 'shared/shared.dart': _other},
    );
    expect(outcome.refusal, isNull);
    expect(outcome.problems, isEmpty, reason: '${outcome.part}');
    return outcome;
  }

  group('a nested class written by hand', () {
    final variants = <String, String>{
      'fromJson on Map<String, dynamic>': '''
final class Inner {
  const Inner();
  factory Inner.fromJson(Map<String, dynamic> json) => const Inner();
  Map<String, dynamic> toJson() => <String, dynamic>{};
}''',
      'a static fromJson': '''
final class Inner {
  const Inner();
  static Inner fromJson(Map<String, Object?> json) => const Inner();
  Map<String, Object?> toJson() => <String, Object?>{};
}''',
      'a generative .fromJson': '''
final class Inner {
  final Object? json;
  Inner.fromJson(Map<String, Object?> this.json);
  Map<String, Object?> toJson() => <String, Object?>{};
}''',
      'a fromJson with an optional parameter, a toJson with one too': '''
final class Inner {
  const Inner();
  factory Inner.fromJson(Map<String, Object?> json, [bool strict = false]) => const Inner();
  Map<String, Object?> toJson({bool short = false}) => <String, Object?>{};
}''',
      'a private class': '''
final class _Inner {
  const _Inner();
  factory _Inner.fromJson(Map<String, Object?> json) => const _Inner();
  Map<String, Object?> toJson() => <String, Object?>{};
}
typedef Inner = _Inner;''',
      'an abstract class with a redirecting factory': '''
abstract class Inner {
  const Inner();
  factory Inner.fromJson(Map<String, Object?> json) = _Impl;
  Map<String, Object?> toJson();
}
final class _Impl extends Inner {
  const _Impl([Map<String, Object?>? json]);
  @override
  Map<String, Object?> toJson() => <String, Object?>{};
}''',
      'a sealed class': '''
sealed class Inner {
  const Inner();
  factory Inner.fromJson(Map<String, Object?> json) => const Leaf();
  Map<String, Object?> toJson();
}
final class Leaf extends Inner {
  const Leaf();
  @override
  Map<String, Object?> toJson() => <String, Object?>{};
}''',
      'an extension type': '''
extension type const Inner(Map<String, Object?> json) {
  factory Inner.fromJson(Map<String, Object?> json) => Inner(json);
  Map<String, Object?> toJson() => json;
}''',
      'a mixin class': '''
mixin class Inner {
  static Inner fromJson(Map<String, Object?> json) => Inner();
  Map<String, Object?> toJson() => <String, Object?>{};
}''',
      'a toJson inherited from a superclass': '''
abstract class Base {
  Map<String, Object?> toJson() => <String, Object?>{};
}
final class Inner extends Base {
  Inner();
  factory Inner.fromJson(Map<String, Object?> json) => Inner();
}''',
    };

    for (final MapEntry(key: name, value: inner) in variants.entries) {
      test('with $name, in every shape of field, compiles', () async {
        // Act
        final outcome = await compiles(
          body:
              '''
$inner

@Json()
final class Outer {
  final Inner one;
  final Inner? maybe;
  final List<Inner> list;
  final List<Inner?> maybeList;
  final Map<String, Inner> byName;
  final List<List<Inner>> grid;
  final Map<String, List<Inner?>>? groups;

  const Outer({
    required this.one,
    this.maybe,
    this.list = const [],
    this.maybeList = const [],
    this.byName = const {},
    this.grid = const [],
    this.groups,
  });
}''',
        );

        // Assert
        expect(outcome.part, contains('JsonModel<'));
      });
    }

    test('from a library imported with a prefix, names it with the prefix', () async {
      // Act
      final outcome = await compiles(
        body: '''
@Json()
final class Outer {
  final o.Other other;
  final Map<o.Kind, List<o.Other?>> byKind;

  const Outer(this.other, this.byKind);
}''',
        imports: "import 'package:app/other.dart' as o;",
      );

      // Assert
      expect(outcome.part, contains('o.Other.fromJson'));
      expect(outcome.part, contains('o.Kind.values'));
    });

    test('from another package, imported with and without a prefix', () async {
      // Act
      final outcome = await compiles(
        body: '''
@Json()
final class Outer {
  final Other other;
  final s.Kind kind;

  const Outer(this.other, this.kind);
}''',
        imports:
            "import 'package:shared/shared.dart';\n"
            "import 'package:shared/shared.dart' as s;",
      );

      // Assert
      expect(outcome.part, contains('Other.fromJson'));
    });

    test('with only a toJson, in a model with fromJson: false', () async {
      // Act
      final outcome = await compiles(
        body: '''
final class Inner {
  const Inner();
  Map<String, Object?> toJson() => <String, Object?>{};
}

@Json(isDecoding: false)
final class Outer {
  final List<Inner> inners;

  const Outer(this.inners);
}''',
        reads: const <String>[],
      );

      // Assert
      expect(outcome.part, contains("UnsupportedError('Inner has no fromJson.')"));
    });

    test('with only a fromJson, in a model with toJson: false', () async {
      // Act
      final outcome = await compiles(
        body: '''
final class Inner {
  const Inner();
  factory Inner.fromJson(Map<String, Object?> json) => const Inner();
}

@Json(isEncoding: false)
final class Outer {
  final Inner inner;

  const Outer(this.inner);
}''',
        writes: const <String>[],
      );

      // Assert
      expect(outcome.part, contains("UnsupportedError('Inner has no toJson.')"));
    });

    test('without fromJson, in a field that fromJson does not read', () async {
      // Act
      final outcome = await compiles(
        body: '''
final class Inner {
  const Inner();
  Map<String, Object?> toJson() => <String, Object?>{};
}

@Json()
final class Outer {
  final int id;
  final Inner inner = const Inner();

  Outer(this.id);
}''',
      );

      // Assert
      expect(outcome.part, contains("'inner': "));
    });
  });

  group('the fields of a model', () {
    test('of its superclass, its mixins, declared again narrower', () async {
      // Act
      final outcome = await compiles(
        body: '''
class Base {
  final num value;
  const Base(this.value);
}

mixin Noted {
  String? note;
}

@Json()
final class Outer extends Base with Noted {
  @override
  final int value;

  Outer(this.value) : super(value);
}''',
      );

      // Assert
      expect(outcome.part, contains(r'JsonType<int> _$outerValue'));
      expect(outcome.part, contains("'note': "));
    });

    test('named like the generated code or like keywords', () async {
      // Act
      final outcome = await compiles(
        body: r'''
@Json()
final class Outer {
  final int json;
  final int value;
  final int model;
  final int a$b;
  final int $;
  final int required;
  final int get;
  final int late;

  const Outer(
    this.json,
    this.value,
    this.model,
    this.a$b,
    this.$, {
    required this.required,
    required this.get,
    required this.late,
  });
}''',
      );

      // Assert
      expect(outcome.part, contains(r"'a\$b'"));
    });

    test('with keys of quotes, dollars, control characters and emoji', () async {
      // Act
      final outcome = await compiles(
        body: r'''
@Json()
final class Outer {
  @JsonName('it\'s')
  final int a;
  @JsonName('\$price')
  final int b;
  @JsonName('line\nbreak\t\u0007\\')
  final int c;
  @JsonName('😀 é')
  final int d;

  const Outer(this.a, this.b, this.c, this.d);
}''',
      );

      // Assert
      expect(outcome.part, contains(r"'line\nbreak\t\u{7}\\'"));
    });

    test('set after the constructor, with or without a value', () async {
      // Act
      final outcome = await compiles(
        body: '''
class Base {
  final String id;
  const Base({required this.id});
}

@Json()
final class Outer extends Base {
  int count = 3;
  String? note = 'x';
  late String code;
  late final int twice = count * 2;

  Outer({required super.id});
}''',
      );

      // Assert
      expect(outcome.part, contains("if (json['count'] != null)"));
      expect(outcome.part, contains("if (json.containsKey('note'))"));
      expect(outcome.part, contains('model.code = '));
      expect(outcome.part, isNot(contains('model.twice')));
    });

    test('given by positional parameters, some optional, or an unnamed factory', () async {
      // Act
      final outcome = await compiles(
        body: '''
@Json()
final class Outer {
  final int a;
  final int b;
  final int? c;

  const Outer._(this.a, this.b, this.c);

  factory Outer(int a, [int b = 2, int? c]) => Outer._(a, b, c);
}''',
      );

      // Assert
      final part = outcome.part!;
      final reads = <String>[
        r"_$outerA.read(json: json, key: 'a'),",
        r"_$outerB.read(json: json, key: 'b', orElse: () => 2),",
        r"_$outerC.read(json: json, key: 'c'),",
      ];
      final positions = reads.map(part.indexOf).toList();
      expect(positions, everyElement(isNonNegative), reason: part);
      expect(positions, orderedEquals(positions.toList()..sort()));
    });

    test('of types written through a typedef', () async {
      // Act
      final outcome = await compiles(
        body: '''
typedef MaybeInt = int?;
typedef Names = List<String>;

@Json()
final class Outer {
  final MaybeInt a;
  final Names names;

  const Outer(this.a, this.names);
}''',
      );

      // Assert
      expect(outcome.part, contains('JsonNullable<int>'));
    });

    test('of a record, through a JsonType', () async {
      // Act
      final outcome = await compiles(
        body: r'''
final class RangeJson extends JsonType<(int, {int to})> {
  const RangeJson();

  @override
  (int, {int to}) decode(Object? json) => (0, to: 1);

  @override
  Object? encode((int, {int to}) value) => <Object?>[value.$1, value.to];
}

@Json()
final class Outer {
  @RangeJson()
  final (int, {int to}) range;
  @RangeJson()
  final List<(int, {int to})?> ranges;

  const Outer(this.range, this.ranges);
}''',
      );

      // Assert
      expect(outcome.part, contains('JsonType<(int, {int to})>'));
    });

    test('of an extension type, through a JsonType, held in a final', () async {
      // Act
      final outcome = await compiles(
        body: '''
extension type const Cents(int value) {}

final class CentsJson extends JsonType<Cents> {
  const CentsJson();

  @override
  Cents decode(Object? json) => Cents(const JsonInt().decode(json));

  @override
  Object? encode(Cents value) => value.value;
}

@Json()
final class Outer {
  @CentsJson()
  final Cents price;
  @CentsJson()
  final Cents? discount;
  @CentsJson()
  final List<Cents> history;

  const Outer({required this.price, this.discount, this.history = const []});
}''',
      );

      // Assert
      expect(outcome.part, contains(r'final JsonType<Cents?> _$outerDiscount = JsonNullable<Cents>(CentsJson());'));
      expect(outcome.part, contains(r'final JsonType<List<Cents>> _$outerHistory = JsonList<Cents>(CentsJson());'));
    });
  });

  group('a library', () {
    test('importing fiber_json with a prefix, with only JsonTypes of its own', () async {
      // Act
      final outcome = await compiles(
        body: '''
final class CentsJson extends j.JsonType<int> {
  const CentsJson();

  @override
  int decode(Object? json) => 0;

  @override
  Object? encode(int value) => value;
}

@j.Json()
final class Outer {
  @CentsJson()
  final int a;

  const Outer(this.a);
}''',
        jsonImport: "import 'package:fiber_json/fiber_json.dart' as j;",
      );

      // Assert
      expect(outcome.part, contains('const j.JsonType<int>'));
    });

    test('with two models whose constants would share a name', () async {
      // Act
      final outcome = await compiles(
        body: '''
@Json()
final class Task {
  final int dueAt;

  const Task(this.dueAt);
}

@Json()
final class TaskDue {
  final int at;

  const TaskDue(this.at);
}''',
        reads: const <String>['Task', 'TaskDue'],
        writes: const <String>['Task', 'TaskDue'],
      );

      // Assert
      expect(outcome.part, contains(r'_$taskDueAt$2'));
    });

    test('with models that hold themselves and each other', () async {
      // Act
      final outcome = await compiles(
        body: r'''
@Json()
final class Tree {
  final List<Tree> children;
  final Leaf? leaf;

  const Tree({this.children = const [], this.leaf});

  factory Tree.fromJson(Map<String, Object?> json) => _$TreeFromJson(json);

  Map<String, Object?> toJson() => _$TreeToJson(this);
}

@Json()
final class Leaf {
  final Tree? tree;

  const Leaf({this.tree});

  factory Leaf.fromJson(Map<String, Object?> json) => _$LeafFromJson(json);

  Map<String, Object?> toJson() => _$LeafToJson(this);
}''',
        reads: const <String>[],
        writes: const <String>[],
      );

      // Assert
      expect(outcome.part, contains('JsonList<Tree>'));
    });

    test('writes the same part each time', () async {
      // Arrange
      const body = r'''
enum Kind { a, @JsonValue('B') b }

@Json(rename: JsonRename.snake, isNullIncluded: false)
final class Outer {
  final Map<Kind, List<int?>> byKind;
  final DateTime? at;

  const Outer(this.byKind, {this.at});
}

Object? roundTrip(Object? json) => _$OuterToJson(_$OuterFromJson(json));''';

      // Act
      final first = await fixture.build(body: body);
      final second = await fixture.build(body: body);

      // Assert
      expect(second.replaceAll(RegExp(r'model\d+'), 'model'), first.replaceAll(RegExp(r'model\d+'), 'model'));
    });
  });

  test('a model without its fromJson and toJson written by hand still compiles', () async {
    // Act
    final outcome = await compiles(
      body: '''
@Json()
final class Outer {
  final int a;

  const Outer(this.a);
}''',
    );

    // Assert
    expect(outcome.part, contains(r'Outer _$OuterFromJson'));
  });

  test('a private model in lib/src/orders/ compiles with its part', () async {
    // Act
    final outcome = await fixture.compile(
      body: r'''
final class _Hidden {
  const _Hidden();

  factory _Hidden.fromJson(Map<String, Object?> json) => const _Hidden();

  Map<String, Object?> toJson() => <String, Object?>{};
}

const _none = _Hidden();

@Json()
final class _Task {
  final _Hidden hidden;
  final Object? extra;

  const _Task({this.hidden = _none, this.extra});

  factory _Task.fromJson(Object? json) => _$_TaskFromJson(json);

  Map<String, Object?> toJson() => _$_TaskToJson(this);
}

Object? write(Object? json) => _Task.fromJson(json).toJson();''',
      name: 'src/orders/task',
    );

    // Assert
    expect(outcome.refusal, isNull);
    expect(outcome.problems, isEmpty, reason: '${outcome.part}');
    expect(outcome.part, contains("part of '../../../../src/orders/task.dart';"));
  });

  test('a model declared in a part of the library goes in its .g.dart', () async {
    // Act
    final outcome = await fixture.compile(
      body: "part 'part_model.dart';",
      files: <String, String>{
        'part_model.dart': r'''
part of 'model_in_part.dart';

@Json()
final class InPart {
  final int a;

  const InPart(this.a);

  factory InPart.fromJson(Object? json) => _$InPartFromJson(json);
}
''',
      },
      name: 'model_in_part',
    );

    // Assert
    expect(outcome.refusal, isNull);
    expect(outcome.problems, isEmpty);
    expect(outcome.part, contains(r'InPart _$InPartFromJson'));
  });

  group('writes only what the library calls, so that no member of the part goes unused', () {
    const model = '''
@Json()
final class Outer {
  final int id;
  final String kind = 'outer';

  const Outer(this.id);
}''';

    test('a model whose fromJson nobody calls has no fromJson', () async {
      // Act
      final outcome = await compiles(body: model, reads: const <String>[]);

      // Assert
      expect(outcome.part, isNot(contains(r'_$OuterFromJson')));
      expect(outcome.part, isNot(contains(r'_$OuterFromObject')));
      expect(outcome.part, contains(r'_$OuterToJson'));
    });

    test('a model whose toJson nobody calls has no toJson, nor the type of a field that only toJson writes', () async {
      // Act
      final outcome = await compiles(body: model, writes: const <String>[]);

      // Assert
      expect(outcome.part, isNot(contains(r'_$OuterToJson')));
      expect(outcome.part, isNot(contains(r'_$OuterEntries')));
      expect(outcome.part, isNot(contains(r'_$outerKind')));
      expect(outcome.part, contains(r'_$outerId'));
    });

    test('a model that nobody calls leaves the part without code', () async {
      // Act
      final outcome = await compiles(body: model, reads: const <String>[], writes: const <String>[]);

      // Assert
      expect(outcome.part, isNot(contains(r'_$')));
      expect(outcome.part!.trimRight().split('\n').last, startsWith("part of '"));
    });

    test('a model with fromJson: false keeps the type of a field that only toJson writes', () async {
      // Act
      final outcome = await compiles(
        body: '''
@Json(isDecoding: false)
final class Outer {
  final int id;
  final String kind = 'outer';

  const Outer(this.id);
}''',
        reads: const <String>[],
      );

      // Assert
      expect(outcome.part, contains(r'_$outerKind'));
    });

    test('a model with toJson: false has no type of a field that only toJson writes', () async {
      // Act
      final outcome = await compiles(
        body: '''
@Json(isEncoding: false)
final class Outer {
  final int id;
  final String kind = 'outer';

  const Outer(this.id);
}''',
        writes: const <String>[],
      );

      // Assert
      expect(outcome.part, isNot(contains(r'_$outerKind')));
    });

    const union = '''
@JsonUnion(fallback: Other)
sealed class Shape {
  const Shape();
}

@Json()
final class Circle extends Shape {
  final double radius;

  const Circle(this.radius);
}

@Json()
final class Other extends Shape {
  final String type;

  const Other(this.type);
}''';

    test('a union read and written writes its cases through it, without their own fromJson', () async {
      // Act
      final outcome = await compiles(body: union, reads: const <String>['Shape'], writes: const <String>['Shape']);

      // Assert
      expect(outcome.part, contains(r'_$CircleFromObject'));
      expect(outcome.part, contains(r'_$CircleToJson'));
      expect(outcome.part, isNot(contains(r'_$CircleFromJson')));
      expect(outcome.part, isNot(contains(r'_$OtherFromJson')));
    });

    test('a union only read has no toJson, for itself or for its cases', () async {
      // Act
      final outcome = await compiles(body: union, reads: const <String>['Shape'], writes: const <String>[]);

      // Assert
      expect(outcome.part, contains(r'_$OtherFromObject'));
      expect(outcome.part, isNot(contains('ToJson')));
      expect(outcome.part, isNot(contains('Entries')));
    });

    test('a union only written has no tag to read, nor a fromJson for its cases', () async {
      // Act
      final outcome = await compiles(body: union, reads: const <String>[], writes: const <String>['Shape']);

      // Assert
      expect(outcome.part, contains(r'_$ShapeToJson'));
      expect(outcome.part, isNot(contains(r'_$shapeTag')));
      expect(outcome.part, isNot(contains('FromObject')));
      expect(outcome.part, isNot(contains('FromJson')));
    });

    test('a case of a union called on its own as well as through the union', () async {
      // Act
      final outcome = await compiles(
        body: union,
        reads: const <String>['Shape', 'Circle'],
        writes: const <String>['Circle'],
      );

      // Assert
      expect(outcome.part, contains(r'_$CircleFromJson'));
      expect(outcome.part, contains(r'_$CircleToJson'));
      expect(outcome.part, isNot(contains(r'_$ShapeToJson')));
      expect(outcome.part, isNot(contains(r'_$OtherToJson')));
    });

    test('a name of the part in a comment or a text of the library is no call', () async {
      // Act
      final outcome = await compiles(
        body:
            '''
$model

/// Reads with _\$OuterFromJson.
const String note = '_\\\$OuterFromJson';''',
        reads: const <String>[],
      );

      // Assert
      expect(outcome.part, isNot(contains(r'_$OuterFromJson')));
    });
  });

  group('a union', () {
    for (final prefix in <String>['json', 'tag', 'value']) {
      test('compiles when fiber_json is imported as $prefix', () async {
        // Act
        final outcome = await compiles(
          body:
              '''
@$prefix.JsonUnion(key: 'kind', rename: $prefix.JsonRename.snake)
sealed class Shape {
  const Shape();

  factory Shape.fromJson(Object? json) => _\$ShapeFromJson(json);

  Map<String, Object?> toJson() => _\$ShapeToJson(this);
}

@$prefix.Json()
final class BigCircle extends Shape {
  final double radius;

  const BigCircle(this.radius);
}

@$prefix.Json()
final class Drawing {
  final List<Shape> shapes;

  const Drawing(this.shapes);
}''',
          reads: const <String>[],
          writes: const <String>[],
          jsonImport: "import 'package:fiber_json/fiber_json.dart' as $prefix;",
        );

        // Assert
        expect(outcome.part, contains("'big_circle' =>"));
      });
    }

    test('compiles with a fallback that keeps its tag', () async {
      // Act
      final outcome = await compiles(
        body: r'''
@JsonUnion(fallback: Other)
sealed class Shape {
  const Shape();

  factory Shape.fromJson(Object? json) => _$ShapeFromJson(json);
}

@Json()
final class Square extends Shape {
  final int side;

  const Square({required this.side});
}

@Json()
final class Other extends Shape {
  final int extra;
  final String type;

  const Other({required this.type, this.extra = 0});
}''',
        reads: const <String>[],
        writes: const <String>['Shape'],
      );

      // Assert
      expect(outcome.part, matches(RegExp(r"_\$OtherEntries\(Other value\) => <String, Object\?>\{\s+'type'")));
    });
  });

  group('a default value', () {
    final variants = <String, String>{
      'naming a static constant of the model': '''
@Json()
final class Retry {
  static const int fallback = 3;
  final int count;
  const Retry({this.count = fallback});
}''',
      'naming a static constant of the model, positional': '''
@Json()
final class Page {
  static const int first = 1;
  final int number;
  const Page([this.number = first]);
}''',
      'naming a private static constant inside a list': '''
@Json()
final class Retry {
  static const int _low = 1;
  static const int _high = 9;
  final List<int> delays;
  const Retry({this.delays = const <int>[_low, _high, Retry._high]});
}''',
      'naming a static constant inside a text': r'''
@Json()
final class Greeting {
  static const String name = 'world';
  final String text;
  const Greeting({this.text = 'hello $name, ${name}!'});
}''',
      'written as a dot shorthand named as a static constant of the model': '''
enum Status { active, closed }

@Json()
final class Ticket {
  static const Status active = Status.closed;
  final Status status;
  const Ticket({this.status = .active});
}''',
      'naming a constant called json': '''
const int json = 3;

@Json()
final class Retry {
  final int count;
  const Retry({this.count = json});
}''',
      'naming a constant called model, with a field set after': '''
const int model = 3;

@Json()
final class Retry {
  final int count;
  int attempts = 0;
  Retry({this.count = model});
}''',
    };
    for (final MapEntry(key: name, value: body) in variants.entries) {
      test('compiles $name', () async {
        // Arrange
        final model = <String>[_modelOf(body)];

        // Act
        final outcome = await compiles(body: body, reads: model, writes: model);

        // Assert
        expect(outcome.part, isNot(contains('orElse: () => fallback')));
      });
    }

    test('qualifies the static constant with the name of the model', () async {
      // Arrange
      final body = variants.values.first;
      final model = <String>[_modelOf(body)];

      // Act
      final outcome = await compiles(body: body, reads: model, writes: model);

      // Assert
      expect(outcome.part, contains('orElse: () => Retry.fallback'));
    });
  });

  group('a key with a rune that a text cannot show', () {
    test('a key with a right-to-left override writes a part without warnings', () async {
      // Arrange
      const body = r'''
@Json()
final class Account {
  @JsonName('role\u202E')
  final String role;

  const Account({required this.role});
}
''';

      // Assert
      await compiles(body: body, reads: const <String>['Account'], writes: const <String>['Account']);
    });

    test('a key with a lone surrogate survives the UTF-8 file of the part', () async {
      // Arrange
      const body = r'''
@Json()
final class Account {
  @JsonName('id\uD800')
  final String id;

  const Account({required this.id});
}

Object? readAccount(Object? json) => _$AccountFromJson(json);
''';

      // Act
      final part = await fixture.build(body: body);

      // Assert
      expect(utf8.decode(utf8.encode(part)), part);
    });
  });
}
