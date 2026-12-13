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
import 'dart:io';

import 'package:fiber_json/fiber_json.dart';
import 'package:json_example/json_example.dart';

const String _body = '''
{
  "name": "Launch",
  "tasks": [
    {
      "id": "1",
      "title": "Write the release notes",
      "due_at": "2026-12-10T09:00:00Z",
      "tags": [{"name": "docs"}],
      "status": "in_progress"
    },
    {"id": "2", "title": "Tag the version"}
  ]
}
''';

const String _wrongDate = '''
{
  "name": "Launch",
  "tasks": [
    {"id": "1", "title": "Write the release notes"},
    {"id": "2", "title": "Tag the version", "due_at": 42}
  ]
}
''';

const String _missingTitle = '{"name": "Launch", "tasks": [{"id": "1"}]}';

void main() {
  final board = Board.fromJson(jsonDecode(_body));
  stdout.writeln('board: ${board.name}');
  for (final task in board.tasks) {
    final tags = task.tags.map((Tag tag) => tag.name).join(', ');
    stdout.writeln(
      '- ${task.title}: ${task.status.name}, due ${task.dueAt}, '
      'tags [$tags]',
    );
  }
  stdout
    ..writeln('written back: ${jsonEncode(board)}')
    ..writeln();

  _readBroken(_wrongDate);
  _readBroken(_missingTitle);
}

void _readBroken(String body) {
  try {
    Board.fromJson(jsonDecode(body));
  } on JsonException catch (error) {
    stdout
      ..writeln('code: ${error.code.name}')
      ..writeln('where: ${error.where}')
      ..writeln('message: ${error.message}')
      ..writeln();
  }
}
