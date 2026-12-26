## 3.0.1

### Fixes

* The generated parts ignore only the lints, with `// ignore_for_file: type=lint`, and no longer `unused_element`: the builder writes only the functions that the library calls, as `_$TaskFromJson` and `_$TaskToJson`, the functions they call, and the `JsonType` of the fields that these read or write. A case of a `@JsonUnion` gets no `fromJson` of its own when only the union reads it, a union only read gets no `toJson`, and a field that only `toJson` writes gets no `JsonType` when `toJson` is not written, so a package that analyzes its generated parts sees no warning.

## 3.0.0

### Breaking changes

* `JsonIntKey` refuses a key that is not written as `encode` writes it: leading zeros and `-0`, as `"007"` or `"-0"`, throw `unknownValue` with the path of the key, where they were read as `7` and `0`. A map keyed by `int` now writes back the keys it read, and two spellings of one key no longer collide. A server that sends such keys needs a `String` key or a converter of your own.

### Fixes

* A field whose converter writes an extension type, as `@CentsJson() final Cents? price`, gets its `JsonType` in a `final` of the part instead of a `const`: the analyzer of Dart 3.14 refuses such a constant with `const_eval_throws_exception` although it compiles, so a package that analyzes its generated parts no longer sees the error. The `const` comes back once the SDK is fixed ([#34](https://github.com/d-fiber/fiber_json/issues/34)).
* A text cut short in the message of a `JsonException` no longer splits a surrogate pair, which became a broken character in UTF-8 logs.
* The message of a `JsonException` writes escaped the control characters of a key in its path and of a text it shows, so a JSON value can no longer write a line break or an escape of the terminal in a log.
* A `NoSuchMethodError` thrown from inside the `toJson` of a value of an `Object?` field is thrown again with its stack, instead of being reported as a value without `toJson`.
* An enum given a number that is not whole is refused as `unknownValue`, with the list of its values, as a whole number is.
* The generated parts write escaped the characters of a key that do not show: control characters, the characters that change the direction or the spacing of a text, and lone surrogates, which a UTF-8 file cannot hold.
* The builder refuses an enum value with two `@JsonValue`, instead of writing a part that does not compile.

## 2.0.0

### Breaking changes

* `JsonBigInt` refuses a text of more than `JsonBigInt.maxDigits` characters, 10 000, with `unknownValue`. Write longer numbers with a converter of your own.
* `JsonDouble` and `JsonNum` refuse NaN and the infinities when read, with `unsupportedValue`, as they did when written. `jsonDecode` never gives them; a map built in code must hold finite numbers.
* An `Object?` or `dynamic` field reads an unmodifiable copy, checked through its lists and maps: a value nested deeper than `Json.maxDepth` throws `tooDeep`, a value that is not of JSON, such as a `DateTime`, throws `wrongType` with its path, and code that changed the list or map of the model must copy it first.
* `JsonAny` writes an object of an `Object?` field by its `toJson()` through `jsonEncode`, and refuses infinity on the web, where it was written as `Infinity`.
* `JsonIntKey` refuses a key that an `int` cannot hold exactly, such as one past 2^53 on the web, where it was read as another key. Use `String` keys for such ids.
* `JsonDateTime` refuses an offset past 23 hours or 59 minutes, such as `+24:00` or `+05:60`, where the date was shifted.

### Fixes

* A text of a million digits no longer holds the isolate for seconds.
* A default value of the constructor that names a static member of the model, such as `this.count = fallback`, is written as `Retry.fallback` in the part, which now compiles; the map of `fromJson` is named `$json` when a default names a constant called `json`, and the model `$model` for `model`. Existing parts do not change.

## 1.1.1

* Requires `analyzer` 14.8.0, `dart_style` 3.1.14 and `meta` 1.19.0 or later, their latest versions.

## 1.1.0

* Adds `package:fiber_json/generator.dart`, to write the parts without `build_runner`: `generateJsonPart` takes a library resolved by `package:analyzer`, its path and the path of its part, and gives the formatted code of the part, or `null` when the library holds no model. `pageWidth` sets the width of the formatter, 120 by default, and `header` writes comments, such as a license, at the top of the part.
* Adds `JsonGenerationException`, thrown by `generateJsonPart` when a model cannot be written, with the `modelName` and the `fieldName` at fault.
* The builder calls `generateJsonPart`, and writes the same parts as before, byte for byte.

## 1.0.0

* Adds `@Json()`: the builder writes `_$<Model>FromJson` and `_$<Model>ToJson` for the annotated class, which declares `factory X.fromJson(Object? json)` and `Map<String, Object?> toJson()` that call them. Since the generated code is a part of the model's library, `jsonEncode(model)` calls `toJson` by itself, private models work, and two models of the same name in two files don't clash.
* Writes the part of each file of models under `lib/gen/json/`, in the same tree as `lib/` (`lib/src/task.dart` declares `part '../gen/json/src/task.g.dart';`), and under `test/gen/json/` for the files of `test/`. Refuses a model whose file declares no part, or one at another path, with the line to write.
* Adds `JsonException`, thrown when a JSON doesn't fit the model, with a `JsonErrorCode`, a message and the path of the key at fault in `where`, such as `tasks[2].due_at`. The model itself is `$`, an ambiguous key is written in brackets (`["a.b"]`), and `toString` shortens a path of hundreds of levels.
* Reads a body that isn't an object as a `wrongType` at `$`, so `Task.fromJson(jsonDecode(body))` needs no cast. A `fromJson` factory that takes a `Map<String, Object?>` works too.
* Fills a missing key with the default of its constructor parameter, a missing nullable key with `null`, and keeps an explicit `null` for a nullable parameter that has another default. A missing required key is a `missingKey`.
* Adds `@JsonName`, `@JsonIgnore`, `JsonRename` and `Json.isNullIncluded` to choose the keys, and `@JsonValue` to write an enum value as another text or number.
* Adds `@JsonFallback()` on an enum value, so that an unknown text or number reads as that value, and `@JsonFallback(value)` on a field, for that field and the items of its lists and maps. Without it, an unknown value is an `unknownValue` that lists the known ones.
* Adds `@JsonUnion` and `@JsonTag`: the `@Json` subclasses of a sealed class are written as one object with a tag, `{"type": "circle", ...}`. An unknown tag is an `unknownValue` that lists the known ones, or reads as the `fallback` subclass, which may keep the tag in a `String` field.
* Reads and writes any class with a `fromJson` (factory, named constructor or static method on a map) and a `toJson` returning a map, `@Json` or not, from any file or package, imported with a prefix or not. A model with `fromJson: false` or `toJson: false` only needs the side it writes.
* Adds `JsonType` and the converters built on it (`JsonInt`, `JsonDateTime`, `JsonList`, `JsonMap`...), which a field annotation applies to a type the builder doesn't know, the items of its lists, sets and maps included.
* Reports what a hand-written `fromJson` or `toJson`, a `JsonType` or a constructor's assertion throws as an `invalidValue` at its key, with the original error in `JsonException.cause`.
* Refuses in `toJson`, as an `unsupportedValue` at its path, `NaN` and the infinities, and any value of an `Object?` or `dynamic` field that isn't JSON and has no `toJson()`, such as a `DateTime` or a `Set`.
* Adds `Json.maxDepth`, 512 by default: objects and lists nested deeper, read or written, throw a `tooDeep` with the path instead of a `StackOverflowError`, a cycle of objects in `toJson` included.
* Writes the fields of superclasses and mixins in `toJson`, takes the type of a field declared again in a subclass, and keeps the own value of a field set after the constructor when its key is missing.
* Refuses an `int` that is a double too large for an `int`, a `DateTime` with a day or time that doesn't exist, a `BigInt` or `int` key with spaces, `+` or `0x`, and two map keys that read the same. Reads a `Map<Object?, Object?>` with text keys as an object.
* Refuses at build time, with what to write instead: two fields at the same key, an unused, doubled or nullable `JsonType` annotation, two enum values written the same, an `Iterable`, a generic model, a type the model's file doesn't import, and a `@JsonUnion` on a class that isn't sealed, with a subclass that lacks `@Json`, two subclasses with the same tag or a field at the key of the tag.
* Declares where each annotation applies, so the analyzer flags `@Json()` on a function.
* Adds an example in `example/`: a board of tasks with nested models, a list, optional keys, an enum written with `@JsonValue`, and the `JsonException` of two broken bodies.
* Names every boolean with `is` in the affirmative: `@Json(isNullIncluded:, isDecoding:, isEncoding:)` and `JsonType.isNullAccepted`.
