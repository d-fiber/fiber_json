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

import 'package:analyzer/dart/constant/value.dart';
import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/dart/element/nullability_suffix.dart';
import 'package:analyzer/dart/element/type.dart';
import 'package:analyzer/dart/element/type_system.dart';
import 'package:fiber_json/src/builder/read/json_type_refusal.dart';
import 'package:fiber_json/src/builder/read/json_visible_names.dart';
import 'package:fiber_json/src/builder/spec/json_type_code.dart';
import 'package:fiber_json/src/builder/write/dart_string.dart';

/// A `JsonType` written as an annotation on a field: `@CentsJson()`.
final class JsonConverterAnnotation {
  /// The expression of the annotation, without its `@`: `CentsJson()`.
  final String code;

  /// The type the converter writes: `Money`.
  final DartType written;

  /// The converter of the annotation [code], for [written].
  const JsonConverterAnnotation({required this.code, required this.written});

  /// The converter that [annotation] is, or null when it is not a
  /// `JsonType`.
  static JsonConverterAnnotation? of(ElementAnnotation annotation) {
    final type = annotation.computeConstantValue()?.type;
    if (type is! InterfaceType) return null;
    for (final supertype in type.allSupertypes) {
      if (supertype.element.name == 'JsonType' &&
          '${supertype.element.library.uri}'.startsWith('package:fiber_json/')) {
        return JsonConverterAnnotation(
          code: annotation.toSource().substring(1),
          written: supertype.typeArguments.single,
        );
      }
    }
    return null;
  }
}

/// A `@JsonFallback(Status.todo)` on a field: the value that unknown ones
/// of its enum read as.
final class JsonFallbackAnnotation {
  /// The enum of the value.
  final EnumElement element;

  /// The value, as the code of the model names it: `Status.todo`.
  final String code;

  /// The fallback [code], a value of [element].
  const JsonFallbackAnnotation({required this.element, required this.code});
}

/// Reads the `JsonType` of the type of one field.
final class JsonTypeReader {
  /// The names that the library of the model sees.
  final JsonVisibleNames names;

  /// The prefix of the names of `fiber_json`: `json.` or empty.
  final String prefix;

  /// The converters of the field.
  final List<JsonConverterAnnotation> converters;

  /// The `@JsonFallback` of the field, or null.
  final JsonFallbackAnnotation? fallback;

  /// Whether the model reads the field, so its classes need a `fromJson`.
  final bool isDecoding;

  /// Whether the model writes the field, so its classes need a `toJson`.
  final bool isEncoding;
  final Set<JsonConverterAnnotation> _used = <JsonConverterAnnotation>{};
  var _isFallbackUsed = false;

  /// The reader of the types of one field.
  JsonTypeReader({
    required this.names,
    required this.prefix,
    required this.converters,
    required this.isDecoding,
    required this.isEncoding,
    this.fallback,
  }) {
    for (final converter in converters) {
      if (converter.written.nullabilitySuffix == NullabilitySuffix.question) {
        throw JsonTypeRefusal(
          '@${converter.code} writes ${_display(converter.written)}: write it '
          'for ${_display(converter.written).replaceFirst(RegExp(r'\?$'), '')}, '
          'and the builder adds null.',
        );
      }
      for (final other in converters) {
        if (!identical(other, converter) && other.written == converter.written) {
          throw JsonTypeRefusal(
            '@${converter.code} and @${other.code} both write '
            '${_display(converter.written)}: keep one.',
          );
        }
      }
    }
  }

  TypeSystem get _types => names.library.typeSystem;

  /// The `JsonType` of [type], or a [JsonTypeRefusal].
  JsonTypeCode read(DartType type) {
    if (type is DynamicType) return _any;
    final isNullable = type.nullabilitySuffix == NullabilitySuffix.question;
    if (type.isDartCoreObject && isNullable) return _any;
    final nonNullable = _types.promoteToNonNull(type);
    final converter = _converterOf(nonNullable);
    final JsonTypeCode inner;
    if (converter != null) {
      _used.add(converter);
      inner = JsonTypeCode(dartType: _code(nonNullable), code: converter.code, isConst: _isConstable(nonNullable));
    } else {
      inner = _nonNullable(nonNullable);
    }
    if (!isNullable) return inner;
    return JsonTypeCode(
      dartType: '${inner.dartType}?',
      code: '${prefix}JsonNullable<${inner.dartType}>(${inner.code})',
      isConst: inner.isConst,
      isEncodingSafely: inner.isEncodingSafely,
    );
  }

  /// Refuses the converters and the fallback that no part of the type
  /// [type] used.
  void checkConverters(DartType type) {
    final fallback = this.fallback;
    if (fallback != null && !_isFallbackUsed) {
      throw JsonTypeRefusal(
        '@JsonFallback(${fallback.code}) gives a value of '
        '${fallback.element.name}, and ${_display(type)} reads none but as '
        'the key of a map, which never falls back: put it on a field of '
        '${fallback.element.name}, or of a list, a set or a map of them.',
      );
    }
    for (final converter in converters) {
      if (_used.contains(converter)) continue;
      throw JsonTypeRefusal(
        '@${converter.code} writes ${_display(converter.written)}, and '
        '${_display(type)} holds none: put it on a field of '
        '${_display(converter.written)}, or of a list, a set or a map of them.',
      );
    }
  }

  JsonTypeCode get _any => JsonTypeCode(dartType: 'Object?', code: '${prefix}JsonAny()', isConst: true);

  JsonConverterAnnotation? _converterOf(DartType type) {
    for (final converter in converters) {
      if (converter.written == type) return converter;
    }
    return null;
  }

  String _code(DartType type) => names.typeCode(type);

  /// Whether the converter of [type] goes in a `const`: not when [type] is an
  /// extension type, as `Cents` in `JsonNullable<Cents>(CentsJson())`, which
  /// the analyzer of Dart 3.14 refuses in a constant although it compiles
  /// (https://github.com/d-fiber/fiber_json/issues/34). Such a converter is
  /// written in a `final`, built once for the part.
  static bool _isConstable(DartType type) => type is! InterfaceType || type.element is! ExtensionTypeElement;

  static String _display(DartType type) => type.getDisplayString();

  JsonTypeCode _nonNullable(DartType type) {
    final simple = switch (type) {
      _ when type.isDartCoreString => 'JsonString',
      _ when type.isDartCoreInt => 'JsonInt',
      _ when type.isDartCoreDouble => 'JsonDouble',
      _ when type.isDartCoreNum => 'JsonNum',
      _ when type.isDartCoreBool => 'JsonBool',
      InterfaceType(:final element) when element.library.isDartCore => switch (element.name) {
        'DateTime' => 'JsonDateTime',
        'Duration' => 'JsonDuration',
        'Uri' => 'JsonUri',
        'BigInt' => 'JsonBigInt',
        _ => null,
      },
      _ => null,
    };
    if (simple != null) {
      return JsonTypeCode(
        dartType: _code(type),
        code: '$prefix$simple()',
        isConst: true,
        isEncodingSafely: simple != 'JsonDouble' && simple != 'JsonNum',
      );
    }
    if (type.isDartCoreObject) {
      throw const JsonTypeRefusal('Object holds any value, null included: declare it Object?.');
    }
    if (type is! InterfaceType) {
      throw JsonTypeRefusal(
        '${_display(type)} is not a type of JSON: declare a class, an enum, a '
        'list, a set or a map, or write a JsonType for it.',
      );
    }
    if (type.isDartCoreList || type.isDartCoreSet) {
      final item = read(type.typeArguments.single);
      final kind = type.isDartCoreList ? 'JsonList' : 'JsonSet';
      return JsonTypeCode(
        dartType: _code(type),
        code: '$prefix$kind<${item.dartType}>(${item.code})',
        isConst: item.isConst,
      );
    }
    if (type.isDartCoreMap) {
      final key = _key(type.typeArguments.first);
      final value = read(type.typeArguments.last);
      return JsonTypeCode(
        dartType: _code(type),
        code:
            '${prefix}JsonMap<${key.dartType}, ${value.dartType}>(key: '
            '${key.code}, value: ${value.code})',
        isConst: key.isConst && value.isConst,
      );
    }
    if (type.isDartCoreIterable) {
      throw JsonTypeRefusal(
        '${_display(type)} may be read lazily or more than once: declare a '
        'List or a Set.',
      );
    }
    final element = type.element;
    if (element is EnumElement) return _enum(element: element, isKey: false);
    return _model(type);
  }

  JsonTypeCode _key(DartType type) {
    if (type.nullabilitySuffix == NullabilitySuffix.question) {
      throw JsonTypeRefusal(
        'The keys of a map of JSON are never null: declare ${_display(type)} '
        'without ?.',
      );
    }
    final converter = _converterOf(type);
    if (converter != null) {
      _used.add(converter);
      return JsonTypeCode(dartType: _code(type), code: converter.code, isConst: _isConstable(type));
    }
    if (type.isDartCoreString) return JsonTypeCode(dartType: _code(type), code: '${prefix}JsonString()', isConst: true);
    if (type.isDartCoreInt) return JsonTypeCode(dartType: _code(type), code: '${prefix}JsonIntKey()', isConst: true);
    if (type case InterfaceType(element: final EnumElement element)) {
      final code = _enum(element: element, isKey: true);
      if (_writesNumbers(element)) {
        throw JsonTypeRefusal(
          'The keys of a map of JSON are texts: give the values of '
          '${element.name} a @JsonValue of text, or none.',
        );
      }
      return code;
    }
    throw JsonTypeRefusal(
      'The keys of a map of JSON are texts: use String, int or an enum as '
      'the key, not ${_display(type)}.',
    );
  }

  /// The `JsonEnum` of [element]; an unknown value of it falls back unless
  /// it [isKey] of a map.
  JsonTypeCode _enum({required EnumElement element, required bool isKey}) {
    final name = names.nameOf(element);
    final entries = <String>[];
    final written = <Object, String>{};
    String? fallback;
    for (final constant in element.constants) {
      Object value = constant.name!;
      var isValueGiven = false;
      for (final annotation in constant.metadata.annotations) {
        final annotationValue = annotation.computeConstantValue();
        if (_isAnnotation(value: annotationValue, name: 'JsonFallback')) {
          if (!(annotationValue!.getField('value')?.isNull ?? true)) {
            throw JsonTypeRefusal(
              'The @JsonFallback of ${element.name}.${constant.name} takes no '
              'value on an enum value: write @JsonFallback().',
            );
          }
          if (fallback != null) {
            throw JsonTypeRefusal(
              '${element.name}.$fallback and ${element.name}.${constant.name} '
              'are both @JsonFallback: keep one.',
            );
          }
          fallback = constant.name;
          continue;
        }
        if (!_isAnnotation(value: annotationValue, name: 'JsonValue')) continue;
        if (isValueGiven) {
          throw JsonTypeRefusal(
            '${element.name}.${constant.name} has two @JsonValue: keep one, '
            'the one it is written as.',
          );
        }
        final field = annotationValue!.getField('value');
        final text = field?.toStringValue();
        final number = field?.toIntValue();
        if (text == null && number == null) {
          throw JsonTypeRefusal(
            'The @JsonValue of ${element.name}.${constant.name} is a text or '
            'a whole number.',
          );
        }
        value = text ?? number!;
        isValueGiven = true;
        entries.add(
          '$name.${constant.name}: '
          '${text == null ? '$number' : dartString(text)}',
        );
      }
      final twin = written[value];
      if (twin != null) {
        throw JsonTypeRefusal(
          '${element.name}.$twin and ${element.name}.${constant.name} are '
          'both written ${value is String ? '"$value"' : value}, so the JSON '
          'cannot tell them apart: give one another @JsonValue.',
        );
      }
      written[value] = constant.name!;
    }
    final map = entries.isEmpty ? '' : ', names: <$name, Object>{${entries.join(', ')}}';
    final fieldFallback = this.fallback;
    final String? fallbackCode;
    if (isKey) {
      fallbackCode = null;
    } else if (fieldFallback != null && fieldFallback.element.baseElement == element.baseElement) {
      _isFallbackUsed = true;
      fallbackCode = fieldFallback.code;
    } else {
      fallbackCode = fallback == null ? null : '$name.$fallback';
    }
    return JsonTypeCode(
      dartType: name,
      code:
          '${prefix}JsonEnum<$name>(values: $name.values$map'
          '${fallbackCode == null ? '' : ', fallback: $fallbackCode'})',
      isConst: true,
      isEncodingSafely: true,
    );
  }

  static bool _writesNumbers(EnumElement element) => element.constants.any(
    (constant) => constant.metadata.annotations.any((annotation) {
      final value = annotation.computeConstantValue();
      return _isJsonValue(value) && value!.getField('value')?.toIntValue() != null;
    }),
  );

  static bool _isJsonValue(DartObject? value) => _isAnnotation(value: value, name: 'JsonValue');

  static bool _isAnnotation({required DartObject? value, required String name}) {
    final element = value?.type?.element;
    return element != null && element.name == name && '${element.library!.uri}'.startsWith('package:fiber_json/');
  }

  JsonTypeCode _model(InterfaceType type) {
    final element = type.element;
    final display = _display(type);
    if (element.typeParameters.isNotEmpty) {
      throw JsonTypeRefusal(
        '$display is generic, which the builder does not write yet: write a '
        'JsonType for it and annotate the field with it.',
      );
    }
    final name = names.nameOf(element);
    final fromJson = _fromJsonOf(element);
    final toJson = type.lookUpMethod('toJson', names.library);
    if (isDecoding && fromJson == null && isEncoding && toJson == null) {
      throw JsonTypeRefusal(
        '$display has no fromJson and toJson: annotate it with @Json() and '
        'add them, or annotate the field with a JsonType that writes it.',
      );
    }
    if (isDecoding) _checkFromJson(type: type, fromJson: fromJson);
    if (isEncoding) _checkToJson(type: type, toJson: toJson);
    final decode = isDecoding ? '$name.fromJson' : "(json) => throw UnsupportedError('$name has no fromJson.')";
    final encode = isEncoding
        ? '(value) => value.toJson()'
        : "(value) => throw UnsupportedError('$name has no toJson.')";
    return JsonTypeCode(
      dartType: name,
      code: '${prefix}JsonModel<$name>(decode: $decode, encode: $encode)',
      isConst: false,
    );
  }

  static ExecutableElement? _fromJsonOf(InterfaceElement element) {
    final constructor = element.getNamedConstructor('fromJson');
    if (constructor != null) return constructor;
    final method = element.getMethod('fromJson');
    return method != null && method.isStatic ? method : null;
  }

  void _checkFromJson({required InterfaceType type, required ExecutableElement? fromJson}) {
    final display = _display(type);
    if (fromJson == null) {
      throw JsonTypeRefusal(
        '$display has no fromJson, which the fromJson of the model calls: add '
        'factory $display.fromJson(Map<String, Object?> json), or annotate '
        'the model with @Json(isDecoding: false).',
      );
    }
    final parameters = fromJson.formalParameters;
    final isTakingAMap =
        parameters.isNotEmpty &&
        parameters.first.isPositional &&
        _types.isSubtypeOf(_jsonObject, parameters.first.type) &&
        !parameters.skip(1).any((parameter) => parameter.isRequired) &&
        (fromJson is ConstructorElement || _types.isSubtypeOf(fromJson.returnType, type));
    if (!isTakingAMap) {
      throw JsonTypeRefusal(
        '$display.fromJson does not create $display from a '
        'Map<String, Object?> alone: give it that one parameter, or annotate '
        'the field with a JsonType that writes $display.',
      );
    }
  }

  void _checkToJson({required InterfaceType type, required MethodElement? toJson}) {
    final display = _display(type);
    if (toJson == null) {
      throw JsonTypeRefusal(
        '$display has no toJson, which the toJson of the model calls: add '
        'Map<String, Object?> toJson(), or annotate the model with '
        '@Json(isEncoding: false).',
      );
    }
    if (toJson.formalParameters.any((parameter) => parameter.isRequired)) {
      throw JsonTypeRefusal(
        '$display.toJson takes arguments, which the toJson of the model '
        'cannot give: make them optional, or annotate the field with a '
        'JsonType that writes $display.',
      );
    }
    if (!_types.isSubtypeOf(toJson.returnType, _jsonObject)) {
      throw JsonTypeRefusal(
        '$display.toJson returns ${_display(toJson.returnType)}, not a '
        'Map<String, Object?>: annotate the field with a JsonType that '
        'writes $display.',
      );
    }
  }

  DartType get _jsonObject => names.library.typeProvider.mapType(
    names.library.typeProvider.stringType,
    names.library.typeProvider.objectQuestionType,
  );
}
