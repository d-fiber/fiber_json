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

import 'package:test/test.dart';

import '../support/models/lock.dart';
import '../support/models/other/tag.dart' as other;
import '../support/models/tag.dart';
import '../support/models/task.dart';

void main() {
  test('jsonEncode calls the toJson of a model by itself', () {
    // Arrange
    final task = Task(id: 't1', title: 'Ship');

    // Act
    final written = jsonDecode(jsonEncode(task)) as Map<String, Object?>;

    // Assert
    expect(written, task.toJson());
    expect(written['title'], 'Ship');
  });

  test('a model held in an Object? field is written by its toJson', () {
    // Arrange
    final task = Task(
      id: 't1',
      title: 'Ship',
      extra: const Tag(name: 'work'),
    );

    // Act
    final written = task.toJson();

    // Assert
    expect(written['extra'], const Tag(name: 'work').toJson());
    expect(
      jsonDecode(jsonEncode(task)),
      containsPair('extra', <String, Object?>{'name': 'work', 'price': null, 'history': <Object?>[]}),
    );
  });

  test('a model private to its file reads and writes itself', () {
    // Act
    final written = lockRoundTrip(<String, Object?>{'code': '1234'});

    // Assert
    expect(written, <String, Object?>{'code': '1234', 'turns': 3});
  });

  test('two models of the same name in two files each have their part', () {
    // Act
    final tag = Tag.fromJson(<String, Object?>{'name': 'work'});
    final otherTag = other.Tag.fromJson(<String, Object?>{'label': 'urgent', 'color_index': 2});

    // Assert
    expect(tag.name, 'work');
    expect(otherTag.label, 'urgent');
    expect(otherTag.colorIndex, 2);
    expect(jsonDecode(jsonEncode(otherTag)), <String, Object?>{'label': 'urgent', 'color_index': 2});
  });
}
