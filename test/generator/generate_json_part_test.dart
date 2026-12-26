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

/// The analyzer resolves each library, which takes long on a busy machine.
@Timeout(Duration(minutes: 2))
@TestOn('vm')
library;

import 'package:fiber_json/generator.dart';
import 'package:fiber_json/src/builder/json_library_writer.dart';
import 'package:fiber_json/src/builder/json_part_generator.dart' show jsonPartPath;
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

import '../support/json_fixture.dart';

const _task = r'''
@Json(rename: JsonRename.snake)
final class Task {
  final String id;
  final DateTime? dueAt;
  final List<String> labelsOfTheTaskWithAVeryLongName;

  const Task({required this.id, this.dueAt, this.labelsOfTheTaskWithAVeryLongName = const <String>[]});

  factory Task.fromJson(Object? json) => _$TaskFromJson(json);

  Map<String, Object?> toJson() => _$TaskToJson(this);
}
''';

String _library({required String part, required String body}) =>
    "import 'package:fiber_json/fiber_json.dart';\n\npart '$part';\n\n$body";

void main() {
  late JsonFixture fixture;
  var count = 0;

  setUpAll(() => fixture = JsonFixture.create());
  tearDownAll(() => fixture.dispose());

  String nextName() => 'library${count++}';

  group('generateJsonPart', () {
    test('writes the part of a library next to it, which declares part of it', () async {
      // Arrange
      final name = nextName();
      final library = await fixture.resolve(
        path: 'lib/$name.dart',
        source: _library(part: '$name.g.dart', body: _task),
      );

      // Act
      final part = generateJsonPart(library: library, path: 'lib/$name.dart', partPath: 'lib/$name.g.dart');

      // Assert
      expect(part, isNotNull);
      expect(part, startsWith('// GENERATED CODE - DO NOT MODIFY BY HAND\n'));
      expect(part, contains("part of '$name.dart';"));
      expect(part, contains(r'Task _$TaskFromJson(Object? json)'));
      expect(part, contains(r'Map<String, Object?> _$TaskToJson(Task value)'));
      expect(part, contains("'due_at'"));
    });

    test('writes the part the builder writes, at the path of the builder', () async {
      // Arrange
      final path = 'lib/${nextName()}.dart';
      final partPath = jsonPartPath(path)!;
      final library = await fixture.resolve(
        path: path,
        source: _library(
          part: p.posix.relative(partPath, from: 'lib'),
          body: _task,
        ),
      );

      // Act
      final part = generateJsonPart(library: library, path: path, partPath: partPath);

      // Assert
      expect(part, jsonPartOf(library: library, path: path));
    });

    test('gives null for a library without a model', () async {
      // Arrange
      final name = nextName();
      final library = await fixture.resolve(
        path: 'lib/$name.dart',
        source: "import 'package:fiber_json/fiber_json.dart';\n\nfinal class Plain {}\n",
      );

      // Act
      final part = generateJsonPart(library: library, path: 'lib/$name.dart', partPath: 'lib/$name.g.dart');

      // Assert
      expect(part, isNull);
    });

    test('breaks the lines at pageWidth', () async {
      // Arrange
      final name = nextName();
      final library = await fixture.resolve(
        path: 'lib/$name.dart',
        source: _library(part: '$name.g.dart', body: _task),
      );

      // Act
      final wide = generateJsonPart(library: library, path: 'lib/$name.dart', partPath: 'lib/$name.g.dart')!;
      final narrow = generateJsonPart(
        library: library,
        path: 'lib/$name.dart',
        partPath: 'lib/$name.g.dart',
        pageWidth: 60,
      )!;

      // Assert
      expect(wide.split('\n').any((line) => line.length > 60), isTrue);
      expect(narrow.split('\n').length, greaterThan(wide.split('\n').length));
      expect(
        narrow.split('\n').where((line) => !line.trimLeft().startsWith('//')).every((line) => line.length <= 60),
        isTrue,
      );
    });

    test('writes the header above the generated code', () async {
      // Arrange
      final name = nextName();
      final library = await fixture.resolve(
        path: 'lib/$name.dart',
        source: _library(part: '$name.g.dart', body: _task),
      );
      const header = '// Copyright (C) 2026 Example\n// Licensed under the MIT license.\n';

      // Act
      final part = generateJsonPart(
        library: library,
        path: 'lib/$name.dart',
        partPath: 'lib/$name.g.dart',
        header: header,
      )!;

      // Assert
      expect(part, startsWith('$header\n// GENERATED CODE - DO NOT MODIFY BY HAND\n'));
      expect(
        part.substring(header.length + 1),
        generateJsonPart(library: library, path: 'lib/$name.dart', partPath: 'lib/$name.g.dart'),
      );
    });

    test('refuses a header that is not made of comments, and a page width below 1', () async {
      // Arrange
      final name = nextName();
      final library = await fixture.resolve(
        path: 'lib/$name.dart',
        source: _library(part: '$name.g.dart', body: _task),
      );

      // Act
      String? generate({String? header, int pageWidth = jsonPageWidth}) => generateJsonPart(
        library: library,
        path: 'lib/$name.dart',
        partPath: 'lib/$name.g.dart',
        header: header,
        pageWidth: pageWidth,
      );

      // Assert
      for (final header in <String>['', 'Copyright', 'int x = 1; // Copyright', '/* unclosed']) {
        expect(() => generate(header: header), throwsArgumentError, reason: header);
      }
      expect(() => generate(pageWidth: 0), throwsArgumentError);
      expect(generate(header: '/* Copyright */'), startsWith('/* Copyright */\n\n'));
    });
  });

  group('JsonGenerationException', () {
    Future<JsonGenerationException> refusalOf({required String body, bool isPartDeclared = true}) async {
      final name = nextName();
      final library = await fixture.resolve(
        path: 'lib/$name.dart',
        source: isPartDeclared
            ? _library(part: '$name.g.dart', body: body)
            : "import 'package:fiber_json/fiber_json.dart';\n\n$body",
      );
      try {
        generateJsonPart(library: library, path: 'lib/$name.dart', partPath: 'lib/$name.g.dart');
      } on JsonGenerationException catch (error) {
        return error;
      }
      fail('generateJsonPart wrote the part of a model it should refuse');
    }

    test('names the model and the field that cannot be written', () async {
      // Arrange
      const body = '''
@Json()
final class Item {
  final Object value;

  const Item({required this.value});
}
''';

      // Act
      final error = await refusalOf(body: body);

      // Assert
      expect(error.modelName, 'Item');
      expect(error.fieldName, 'value');
      expect(error.message, contains('declare it Object?'));
      expect(error.element, isNotNull);
      expect(error.toString(), startsWith('JsonGenerationException: Item.value: The field value'));
    });

    test('names the constructor parameter that matches no field', () async {
      // Arrange
      const body = '''
@Json()
final class Item {
  final String id;

  const Item({required this.id, required String other});
}
''';

      // Act
      final error = await refusalOf(body: body);

      // Assert
      expect(error.modelName, 'Item');
      expect(error.fieldName, 'other');
      expect(error.message, contains('matches no public field'));
    });

    test('names the model alone when the model as a whole is at fault', () async {
      // Arrange
      const body = '''
@Json()
abstract class Item {
  final String id;

  const Item(this.id);
}
''';

      // Act
      final error = await refusalOf(body: body);

      // Assert
      expect(error.modelName, 'Item');
      expect(error.fieldName, isNull);
      expect(error.toString(), startsWith('JsonGenerationException: Item: Item is abstract'));
    });

    test('gives the part to declare when the library declares none', () async {
      // Arrange
      const body = '''
@Json()
final class Item {
  final String id;

  const Item({required this.id});
}
''';

      // Act
      final error = await refusalOf(body: body, isPartDeclared: false);

      // Assert
      expect(error.modelName, 'Item');
      expect(error.message, contains("add part '"));
      expect(error.message, isNot(contains('gen/json')));
    });

    test('names nothing when it knows no model', () {
      // Arrange
      const error = JsonGenerationException(message: 'The library cannot be read.');

      // Act
      final text = error.toString();

      // Assert
      expect(text, 'JsonGenerationException: The library cannot be read.');
    });
  });
}
