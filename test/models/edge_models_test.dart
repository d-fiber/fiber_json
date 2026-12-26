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

import '../support/models/edge.dart';

Matcher _fault({required JsonErrorCode code, required String where}) => throwsA(
  isA<JsonException>().having((error) => error.code, 'code', code).having((error) => error.where, 'where', where),
);

void main() {
  final parcel = <String, Object?>{
    'id': 'p1',
    'weight': 3.0,
    'stamped_at': '2026-12-05T08:00:00.000Z',
    'json': 7,
    'value': 'val',
    r'a$b': 2,
    'required': 'no',
    'size.cm': 40,
    '[0]': 1,
    'é ü 😀\n': 'unicode',
    'note': 'hello',
    'age': <String, Object?>{'years': 30},
    'code': 'C-1',
    'count': 9,
    'comment': 'fine',
  };

  group('Parcel', () {
    test('reads the fields of its superclass, its mixin and its own', () {
      // Act
      final read = Parcel.fromJson(parcel);

      // Assert
      expect(read.id, 'p1');
      expect(read.weight, 3);
      expect(read.stampedAt, DateTime.utc(2026, 12, 5, 8));
      expect(read.json, 7);
      expect(read.value, 'val');
      expect(read.a$b, 2);
      expect(read.required, 'no');
      expect(read.sizeCm, 40);
      expect(read.first, 1);
      expect(read.unicode, 'unicode');
      expect(read.age!.years, 30);
      expect(read.code, 'C-1');
      expect(read.count, 9);
      expect(read.comment, 'fine');
    });

    test('writes no static field, no getter, no ignored field', () {
      // Act
      final json = Parcel.fromJson(parcel).toJson();

      // Assert
      expect(json.keys, isNot(contains('instances')));
      expect(json.keys, isNot(contains('display')));
      expect(json.keys, isNot(contains('selected')));
    });

    test('writes a late final field with a value, and never reads it', () {
      // Act
      final read = Parcel.fromJson(<String, Object?>{...parcel, 'summary': 'ignored'});

      // Assert
      expect(read.summary, 'p1:3');
      expect(read.toJson()['summary'], 'p1:3');
    });

    test('an ignored field keeps its default whatever the JSON says', () {
      // Act
      final read = Parcel.fromJson(<String, Object?>{...parcel, 'selected': true});

      // Assert
      expect(read.selected, isFalse);
    });

    test('a nullable field with a default reads an explicit null as null', () {
      // Act
      final explicit = Parcel.fromJson(<String, Object?>{...parcel, 'note': null});
      final missing = Parcel.fromJson(<String, Object?>{...parcel}..remove('note'));

      // Assert
      expect(explicit.note, isNull);
      expect(missing.note, 'default');
    });

    test('a field set after the constructor keeps its value when its key is missing', () {
      // Act
      final read = Parcel.fromJson(
        <String, Object?>{...parcel}
          ..remove('count')
          ..remove('comment')
          ..remove('stamped_at'),
      );

      // Assert
      expect(read.count, 3);
      expect(read.comment, 'none');
      expect(read.stampedAt, isNull);
    });

    test('a field set after the constructor reads an explicit null as the type says', () {
      // Act
      final read = Parcel.fromJson(<String, Object?>{...parcel, 'count': null, 'comment': null});

      // Assert
      expect(read.count, 3);
      expect(read.comment, isNull);
    });

    test('a late field without a value needs its key', () {
      // Assert
      expect(
        () => Parcel.fromJson(<String, Object?>{...parcel}..remove('code')),
        _fault(code: JsonErrorCode.missingKey, where: 'code'),
      );
    });

    test('names the keys with dots, brackets or spaces in quotes', () {
      // Assert
      expect(
        () => Parcel.fromJson(<String, Object?>{...parcel, 'size.cm': 'big'}),
        _fault(code: JsonErrorCode.wrongType, where: '["size.cm"]'),
      );
      expect(
        () => Parcel.fromJson(<String, Object?>{...parcel, '[0]': 'one'}),
        _fault(code: JsonErrorCode.wrongType, where: '["[0]"]'),
      );
      expect(
        () => Parcel.fromJson(<String, Object?>{...parcel, 'é ü 😀\n': 1}),
        _fault(code: JsonErrorCode.wrongType, where: r'["é ü 😀\n"]'),
      );
    });

    test('an assertion of a nested constructor names its key', () {
      // Assert
      expect(
        () => Parcel.fromJson(<String, Object?>{
          ...parcel,
          'age': <String, Object?>{'years': -1},
        }),
        throwsA(
          isA<JsonException>()
              .having((error) => error.code, 'code', JsonErrorCode.invalidValue)
              .having((error) => error.where, 'where', 'age')
              .having((error) => error.cause, 'cause', isA<AssertionError>())
              .having((error) => error.message, 'message', contains('an age is never negative')),
        ),
      );
    });

    test('the assertion of the model read first is wrapped at its root', () {
      // Assert
      expect(
        () => Age.fromJson(<String, Object?>{'years': -1}),
        throwsA(
          isA<JsonException>()
              .having((error) => error.code, 'code', JsonErrorCode.invalidValue)
              .having((error) => error.where, 'where', r'$')
              .having((error) => error.path, 'path', isEmpty)
              .having((error) => error.cause, 'cause', isA<AssertionError>()),
        ),
      );
    });

    test('ignores the keys it does not know, and does not fold the case', () {
      // Act
      final read = Parcel.fromJson(<String, Object?>{
        ...parcel,
        'unknown': <Object?>[1, 2],
        'ID': 'other',
      });

      // Assert
      expect(read.id, 'p1');
      expect(
        () => Parcel.fromJson(<String, Object?>{...parcel, 'ID': 'p1'}..remove('id')),
        _fault(code: JsonErrorCode.missingKey, where: 'id'),
      );
    });
  });

  group('Score, with an optional positional parameter', () {
    test('reads its positional parameter, or its default when the key is missing', () {
      // Act
      final given = Score.fromJson(<String, Object?>{'points': 3});
      final missing = Score.fromJson(<String, Object?>{});

      // Assert
      expect(<int>[given.points, missing.points], <int>[3, 1]);
    });

    test('comes back from its JSON as it was written', () {
      // Arrange
      const score = Score(7);

      // Act
      final again = Score.fromJson(jsonDecode(jsonEncode(score.toJson())) as Map<String, Object?>);

      // Assert
      expect(again.points, 7);
    });
  });

  group('Sparse, with isNullIncluded: false', () {
    test('leaves out a null dynamic field too', () {
      // Act
      final json = const Sparse().toJson();

      // Assert
      expect(json, <String, Object?>{'pages': <String, Object?>{}});
    });

    test('leaves out the null fields of the nested models, keeps the null items', () {
      // Act
      final json = const Sparse(values: <int?>[null, 1], child: Sparse(other: 2)).toJson();

      // Assert
      expect(json, <String, Object?>{
        'values': <Object?>[null, 1],
        'child': <String, Object?>{'other': 2, 'pages': <String, Object?>{}},
        'pages': <String, Object?>{},
      });
    });

    test('writes int keys as texts and reads them back', () {
      // Act
      final json = jsonDecode(jsonEncode(const Sparse(pages: <int, String>{-1: 'a', 10: 'b'}))) as Map<String, Object?>;

      // Assert
      expect(json['pages'], <String, Object?>{'-1': 'a', '10': 'b'});
      expect(Sparse.fromJson(json).pages, <int, String>{-1: 'a', 10: 'b'});
    });

    test('refuses two keys that read as the same int', () {
      // Assert
      expect(
        () => Sparse.fromJson(<String, Object?>{
          'pages': <String, Object?>{'1': 'a', '01': 'b'},
        }),
        _fault(code: JsonErrorCode.unknownValue, where: 'pages.01'),
      );
    });

    test('keeps an Object? or a dynamic field as jsonDecode gives it', () {
      // Act
      final read = Sparse.fromJson(<String, Object?>{
        'loose': <Object?>[1, 'a', null],
        'other': <String, Object?>{'deep': true},
      });

      // Assert
      expect(read.loose, <Object?>[1, 'a', null]);
      expect(read.other, <String, Object?>{'deep': true});
    });

    test('a non-JSON value in an Object? field fails in toJson, with its path', () {
      // Arrange
      final sparse = Sparse(
        child: Sparse(
          other: <String, Object?>{
            'dates': <Object?>[1, DateTime(2026)],
          },
        ),
      );

      // Assert
      expect(
        sparse.toJson,
        throwsA(
          isA<JsonException>()
              .having((error) => error.code, 'code', JsonErrorCode.unsupportedValue)
              .having((error) => error.where, 'where', 'child.other.dates[1]')
              .having((error) => error.message, 'message', contains('DateTime')),
        ),
      );
    });

    test('an Object? field writes JSON as it is, and calls toJson as jsonEncode does', () {
      // Arrange
      final values = <Object?>[1, 'a', null, true, 2.5];
      final sparse = Sparse(loose: values, other: <Object?, Object?>{'age': const Age(3)});

      // Act
      final json = sparse.toJson();

      // Assert
      expect(identical(json['loose'], values), isTrue);
      expect(json['other'], <String, Object?>{
        'age': <String, Object?>{'years': 3},
      });
      expect(jsonDecode(jsonEncode(json)), json);
    });

    test('an Object? field refuses NaN, a Set and keys that are not texts', () {
      // Assert
      Matcher unsupported(String where) => throwsA(
        isA<JsonException>()
            .having((error) => error.code, 'code', JsonErrorCode.unsupportedValue)
            .having((error) => error.where, 'where', where),
      );
      expect(const Sparse(loose: <Object?>[double.nan]).toJson, unsupported('loose[0]'));
      expect(const Sparse(other: <int>{1}).toJson, unsupported('other'));
      expect(const Sparse(other: <int, int>{1: 1}).toJson, unsupported('other'));
    });
  });
}
