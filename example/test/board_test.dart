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
import 'package:json_example/json_example.dart';
import 'package:test/test.dart';

JsonException? _errorOf(void Function() read) {
  try {
    read();
  } on JsonException catch (error) {
    return error;
  }
  return null;
}

void main() {
  test('a board reads its nested tasks and tags', () {
    final Object? json = jsonDecode('''
      {
        "name": "Launch",
        "tasks": [{
          "id": "1",
          "title": "Write the release notes",
          "due_at": "2026-12-10T09:00:00Z",
          "tags": [{"name": "docs"}],
          "status": "in_progress"
        }]
      }
    ''');

    final board = Board.fromJson(json);

    final task = board.tasks.single;
    expect(board.name, 'Launch');
    expect(task.title, 'Write the release notes');
    expect(task.dueAt, DateTime.utc(2026, 12, 10, 9));
    expect(task.tags.single.name, 'docs');
    expect(task.status, Status.inProgress);
  });

  test('a task without its optional keys takes their defaults', () {
    final Object? json = jsonDecode('{"id": "2", "title": "Tag the version"}');

    final task = Task.fromJson(json);

    expect(task.dueAt, isNull);
    expect(task.tags, isEmpty);
    expect(task.status, Status.todo);
  });

  test('a board written to JSON gives the keys the server reads', () {
    final board = Board(
      name: 'Launch',
      tasks: <Task>[
        Task(
          id: '1',
          title: 'Write the release notes',
          dueAt: DateTime.utc(2026, 12, 10, 9),
          tags: const <Tag>[Tag(name: 'docs')],
          status: Status.inProgress,
        ),
      ],
    );

    final Object? json = jsonDecode(jsonEncode(board));

    expect(json, <String, Object?>{
      'name': 'Launch',
      'tasks': <Object?>[
        <String, Object?>{
          'id': '1',
          'title': 'Write the release notes',
          'due_at': '2026-12-10T09:00:00.000Z',
          'tags': <Object?>[
            <String, Object?>{'name': 'docs'},
          ],
          'status': 'in_progress',
        },
      ],
    });
  });

  test('a value of the wrong type is named by its path', () {
    final Object? json = jsonDecode('''
      {"name": "Launch", "tasks": [
        {"id": "1", "title": "Write the release notes"},
        {"id": "2", "title": "Tag the version", "due_at": 42}
      ]}
    ''');

    final error = _errorOf(() => Board.fromJson(json));

    expect(error?.code, JsonErrorCode.wrongType);
    expect(error?.where, 'tasks[1].due_at');
  });

  test('a missing required key is named by its path', () {
    final Object? json = jsonDecode('{"name": "Launch", "tasks": [{"id": "1"}]}');

    final error = _errorOf(() => Board.fromJson(json));

    expect(error?.code, JsonErrorCode.missingKey);
    expect(error?.where, 'tasks[0].title');
  });
}
