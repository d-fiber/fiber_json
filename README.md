<h1 align="center">fiber_json</h1>

<p align="center">
  <strong>Models that read and write themselves as JSON, with errors that name the key at fault.</strong>
</p>

<p align="center">
  <a href="https://pub.dev/packages/fiber_json"><img src="https://img.shields.io/pub/v/fiber_json.svg" alt="pub version"></a>
  <a href="https://github.com/d-fiber/fiber_json/actions/workflows/ci.yml"><img src="https://github.com/d-fiber/fiber_json/actions/workflows/ci.yml/badge.svg?branch=main" alt="CI"></a>
  <a href="https://pub.dev/packages/fiber_json/score"><img src="https://img.shields.io/pub/points/fiber_json" alt="pub points"></a>
  <a href="https://github.com/d-fiber/fiber_json/blob/main/LICENSE"><img src="https://img.shields.io/badge/license-proprietary-lightgrey.svg" alt="License"></a>
</p>

<p align="center">
  <a href="https://pub.dev/documentation/fiber_json/latest/">API reference</a> |
  <a href="https://github.com/d-fiber/fiber_json/blob/main/example/bin/main.dart">Example</a> |
  <a href="https://github.com/d-fiber/fiber_json/blob/main/CHANGELOG.md">Changelog</a>
</p>

You annotate a class with `@Json()`, and a builder writes its `fromJson` and `toJson`. When a server sends something that doesn't fit, you get a `JsonException` that says exactly where:

```text
tasks[2].due_at: expected a date written as text, found 42 (int)
```

The generated code is pure Dart and works on every platform. Generic models such as `Page<T>` aren't written yet.

## Features

- **Errors with a path.** Every `JsonException` carries a `JsonErrorCode` and the path of the key at fault, nested lists and maps included.
- **Keys your way.** `JsonRename` for the whole model, `@JsonName` and `@JsonIgnore` per field, `@JsonValue` for the values of an enum.
- **Unions and fallbacks.** `@JsonUnion` and `@JsonTag` write the subclasses of a sealed class with a tag, and `@JsonFallback` reads an unknown value as a known one.
- **Any type.** A class with its own `fromJson` and `toJson`, from any package, and `JsonType` converters for the types the builder doesn't know.
- **Checked at build time.** Two fields at the same key, an unsupported type or a broken union stop the build with what to write instead.

## Installation

```sh
dart pub add fiber_json
dart pub add dev:build_runner
```

## Quick start

```dart
// lib/src/task.dart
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

```sh
dart run build_runner build
```

The build writes `lib/gen/json/src/task.g.dart`. `Task.fromJson(jsonDecode(body))` then needs no cast, and `jsonEncode(task)` calls `toJson` by itself.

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

## Documentation

- [API reference](https://pub.dev/documentation/fiber_json/latest/) for every annotation, converter and error code.
- [Example](https://github.com/d-fiber/fiber_json/blob/main/example/bin/main.dart) for a board of nested tasks, read, written back, then read from broken bodies.
- [Changelog](https://github.com/d-fiber/fiber_json/blob/main/CHANGELOG.md) for the changes of each version.

## Testing

`dart test` runs the suite on the VM, and `dart test --platform chrome` on the web. A long seeded fuzz, tagged `fuzz`, is skipped by default: 20 000 values of JSON read and written back, 5 000 dates, and a `BigInt` of a million digits refused in time. Run it with:

```sh
dart test --run-skipped --tags fuzz
```

## License

Copyright (C) 2026 Fiber. All rights reserved. The terms are in [LICENSE](https://github.com/d-fiber/fiber_json/blob/main/LICENSE).
