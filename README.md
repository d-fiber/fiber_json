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

The changes are in [CHANGELOG.md](https://github.com/d-fiber/fiber_json/blob/main/CHANGELOG.md).
