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

import '../support/models/tree.dart';

String _nested(int depth) => '${'{"name":"n","children":[' * depth}{"name":"leaf"}${']}' * depth}';

void main() {
  test('a model that holds itself reads and writes its whole tree', () {
    // Arrange
    final json = <String, Object?>{
      'name': 'root',
      'children': <Object?>[
        <String, Object?>{
          'name': 'a',
          'children': <Object?>[
            <String, Object?>{'name': 'a1', 'children': <Object?>[]},
          ],
        },
        <String, Object?>{'name': 'b', 'children': <Object?>[]},
      ],
    };

    // Act
    final tree = Tree.fromJson(json);

    // Assert
    expect(tree.children.first.children.single.name, 'a1');
    expect(tree.toJson(), json);
  });

  test('two models that hold each other read and write each other', () {
    // Act
    final folder = Folder.fromJson(<String, Object?>{
      'name': 'docs',
      'documents': <Object?>[
        <String, Object?>{
          'title': 'readme',
          'parent': <String, Object?>{'name': 'root'},
        },
      ],
    });

    // Assert
    expect(folder.documents.single.parent!.name, 'root');
    expect(folder.toJson(), <String, Object?>{
      'name': 'docs',
      'documents': <Object?>[
        <String, Object?>{
          'title': 'readme',
          'parent': <String, Object?>{'name': 'root', 'documents': <Object?>[]},
        },
      ],
    });
  });

  test('names the key at fault deep in the tree', () {
    // Assert
    expect(
      () => Tree.fromJson(
        jsonDecode('{"name":"r","children":[{"name":"a"},{"name":"b","children":[{"name":5}]}]}')
            as Map<String, Object?>,
      ),
      throwsA(isA<JsonException>().having((error) => error.where, 'where', 'children[1].children[0].name')),
    );
  });

  int depthOf(Tree tree) {
    var depth = 0;
    for (var node = tree; node.children.isNotEmpty; depth++) {
      node = node.children.single;
    }
    return depth;
  }

  Matcher tooDeep({required int segments}) => throwsA(
    isA<JsonException>()
        .having((error) => error.code, 'code', JsonErrorCode.tooDeep)
        .having((error) => error.path, 'path', hasLength(segments))
        .having((error) => error.message, 'message', contains('512')),
  );

  test('reads a tree as deep as Json.maxDepth allows', () {
    // Arrange
    final json = jsonDecode(_nested(255));

    // Act
    final tree = Tree.fromJson(json);

    // Assert
    expect(depthOf(tree), 255);
    expect(depthOf(Tree.fromJson(tree.toJson())), 255);
  });

  test('refuses a tree one level deeper, with the path to the level', () {
    // Arrange
    final json = jsonDecode(_nested(256));

    // Assert
    expect(() => Tree.fromJson(json), tooDeep(segments: 512));
    expect(
      () => Tree.fromJson(json),
      throwsA(
        isA<JsonException>().having((error) => error.where, 'where', startsWith('children[0].children[0].children[0]')),
      ),
    );
  });

  test('refuses a tree 100 000 levels deep rather than overflow the stack', () {
    // Arrange
    final json = jsonDecode(_nested(100000));

    // Assert
    expect(() => Tree.fromJson(json), tooDeep(segments: 512));
  });

  test('Json.maxDepth raises the limit for a deeper model', () {
    // Arrange
    final json = jsonDecode(_nested(400));
    Json.maxDepth = 802;
    addTearDown(() => Json.maxDepth = 512);

    // Act
    final tree = Tree.fromJson(json);

    // Assert
    expect(depthOf(tree), 400);
    expect(depthOf(Tree.fromJson(tree.toJson())), 400);
  });

  test('a refusal leaves the depth as it was', () {
    // Arrange
    final deep = jsonDecode(_nested(300));
    final shallow = jsonDecode(_nested(255));

    // Act
    for (var round = 0; round < 3; round++) {
      expect(() => Tree.fromJson(deep), throwsA(isA<JsonException>()));
    }

    // Assert
    expect(depthOf(Tree.fromJson(shallow)), 255);
  });

  test('a chain of 512 models, one per level, reads and writes', () {
    // Arrange
    final json = jsonDecode('${'{"id":1,"next":' * 511}{"id":2}${'}' * 511}') as Map<String, Object?>;

    // Act
    final chain = Chain.fromJson(json);
    var length = 1;
    for (var link = chain.next; link != null; link = link.next) {
      length++;
    }

    // Assert
    expect(length, 512);
    expect(chain.toJson, returnsNormally);
  });

  test('toJson of a cycle is refused with its path rather than looping', () {
    // Arrange
    final first = Chain(1);
    final second = Chain(2)..next = first;
    first.next = second;

    // Assert
    expect(first.toJson, tooDeep(segments: 512));
    expect(
      first.toJson,
      throwsA(isA<JsonException>().having((error) => error.where, 'where', startsWith('next.next.next'))),
    );
  });

  test('a cycle through an Object? field is refused too', () {
    // Arrange
    final loop = <Object?>[];
    loop.add(loop);

    // Assert
    expect(
      () => const JsonAny().encode(loop),
      throwsA(isA<JsonException>().having((error) => error.code, 'code', JsonErrorCode.tooDeep)),
    );
  });
}
