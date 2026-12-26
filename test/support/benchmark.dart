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

import 'models/line.dart';

/// Compares the code the builder writes with code written by hand, on
/// 100 000 lines read from a payload of about 10 MB:
/// `dart run test/support/benchmark.dart`, or faster and closer to an
/// app, `dart compile exe test/support/benchmark.dart`.
void main() {
  final payload = jsonEncode(<Object?>[
    for (var index = 0; index < 100000; index++)
      <String, Object?>{
        'id': 'line-$index',
        'quantity': index % 7,
        'price': index / 3,
        'created_at': DateTime.utc(2026).add(Duration(minutes: index)).toIso8601String(),
        'state': LineState.values[index % 3].name,
        'tags': <String>['a$index', 'b'],
        'note': index.isEven ? null : 'note $index',
      },
  ]);
  final json = (jsonDecode(payload) as List<Object?>).cast<Map<String, Object?>>();
  final lines = json.map(Line.fromJson).toList();
  final handLines = json.map(HandLine.fromJson).toList();
  stdout.writeln('payload: ${(payload.length / 1000000).toStringAsFixed(1)} MB');
  _measure(name: 'jsonDecode alone', run: () => jsonDecode(payload));
  _measure(name: 'fromJson, generated', run: () => json.map(Line.fromJson).toList());
  _measure(name: 'fromJson, by hand', run: () => json.map(HandLine.fromJson).toList());
  _measure(name: 'toJson, generated', run: () => lines.map((line) => line.toJson()).toList());
  _measure(name: 'toJson, by hand', run: () => handLines.map((line) => line.toJson()).toList());
}

void _measure({required String name, required Object? Function() run}) {
  for (var round = 0; round < 3; round++) {
    run();
  }
  final times = <int>[];
  for (var round = 0; round < 7; round++) {
    final stopwatch = Stopwatch()..start();
    run();
    times.add(stopwatch.elapsedMilliseconds);
  }
  times.sort();
  stdout.writeln('$name: ${times[times.length ~/ 2]} ms');
}
