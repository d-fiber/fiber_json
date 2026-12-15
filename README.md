# fiber_json

[![pub package](https://img.shields.io/pub/v/fiber_json.svg)](https://pub.dev/packages/fiber_json)
[![CI](https://github.com/d-fiber/fiber_json/actions/workflows/ci.yml/badge.svg)](https://github.com/d-fiber/fiber_json/actions/workflows/ci.yml)

Models that read and write themselves as JSON, with errors that name the key at fault.

You annotate a class with `@Json()`, and a builder writes its `fromJson` and `toJson`. When a server sends something that doesn't fit, you get a `JsonException` that says exactly where: `tasks[2].due_at: expected a date written as text, found 42 (int)`. The generated code is pure Dart and works on every platform. Generic models such as `Page<T>` aren't written yet.

## Installation

```sh
dart pub add fiber_json
dart pub add dev:build_runner
```

## Usage

```dart
import 'package:fiber_json/fiber_json.dart';

part '../gen/json/src/task.g.dart';

@Json(rename: JsonRename.snake)
final class Task {
  final String id;
  final DateTime? dueAt; // "due_at" in the JSON

  const Task({required this.id, this.dueAt});

  factory Task.fromJson(Object? json) => _$TaskFromJson(json);

  Map<String, Object?> toJson() => _$TaskToJson(this);
}
```

Then `dart run build_runner build` writes `lib/gen/json/src/task.g.dart`. See [`example/bin/main.dart`](https://github.com/d-fiber/fiber_json/blob/main/example/bin/main.dart) for a board of nested tasks, read, written back, then read from broken bodies.

## Generating without build_runner

A tool that resolves libraries with `package:analyzer` can write the parts itself: `generateJsonPart` of `package:fiber_json/generator.dart` takes a resolved library, its path and the path of its part, and gives the formatted code of the part, or `null` when the library holds no model. The builder calls the same function, so both write the same code.

```dart
import 'dart:io';

import 'package:analyzer/dart/analysis/analysis_context_collection.dart';
import 'package:analyzer/dart/analysis/results.dart';
import 'package:fiber_json/generator.dart';

Future<void> main() async {
  final root = Directory.current.path;
  final session = AnalysisContextCollection(includedPaths: [root]).contextFor(root).currentSession;
  final result = await session.getResolvedLibrary('$root/lib/task.dart');
  if (result is! ResolvedLibraryResult) return;
  try {
    final part = generateJsonPart(
      library: result.element,
      path: 'lib/task.dart',
      partPath: 'lib/task.g.dart', // lib/task.dart declares part 'task.g.dart';
      pageWidth: 80,
      header: '// Copyright (C) 2026 Example',
    );
    if (part != null) File('$root/lib/task.g.dart').writeAsStringSync(part);
  } on JsonGenerationException catch (error) {
    stderr.writeln(error); // JsonGenerationException: Task.dueAt: The field dueAt cannot be written as JSON. ...
  }
}
```

The changes are in [CHANGELOG.md](https://github.com/d-fiber/fiber_json/blob/main/CHANGELOG.md).
