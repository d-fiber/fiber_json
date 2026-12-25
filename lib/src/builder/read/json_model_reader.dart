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
import 'package:fiber_json/src/annotation/json.dart';
import 'package:fiber_json/src/builder/read/json_default_code.dart';
import 'package:fiber_json/src/builder/read/json_names.dart';
import 'package:fiber_json/src/builder/read/json_type_reader.dart';
import 'package:fiber_json/src/builder/read/json_type_refusal.dart';
import 'package:fiber_json/src/builder/read/json_visible_names.dart';
import 'package:fiber_json/src/builder/spec/json_model_spec.dart';
import 'package:source_gen/source_gen.dart';

/// Reads a class annotated with `@Json` into the [JsonModelSpec] the
/// builder writes, or throws an [InvalidGenerationSourceError] that says
/// what to change.
final class JsonModelReader {
  /// The prefix of the names of `fiber_json` in the library: `json.` or
  /// empty.
  final String prefix;

  /// The names that the library of the models sees.
  final JsonVisibleNames names;

  /// The reader of the models of the library of [names], which imports
  /// `fiber_json` with [prefix].
  const JsonModelReader({required this.prefix, required this.names});

  /// Whether [value] is an annotation of `fiber_json` named [name].
  static bool isAnnotation({required DartObject? value, required String name}) {
    final element = value?.type?.element;
    return element != null && element.name == name && '${element.library?.uri}'.startsWith('package:fiber_json/');
  }

  /// The `@Json` annotation of [element], or null.
  static ElementAnnotation? jsonAnnotationOf(Element element) => _annotationOf(element: element, name: 'Json');

  /// The `@JsonUnion` annotation of [element], or null.
  static ElementAnnotation? unionAnnotationOf(Element element) => _annotationOf(element: element, name: 'JsonUnion');

  static ElementAnnotation? _annotationOf({required Element element, required String name}) {
    for (final annotation in element.metadata.annotations) {
      if (isAnnotation(value: annotation.computeConstantValue(), name: name)) {
        return annotation;
      }
    }
    return null;
  }

  /// The sealed class annotated with `@JsonUnion` [element] directly
  /// extends, implements or mixes in, or null.
  static InterfaceElement? unionOf(InterfaceElement element) {
    final unions = <InterfaceElement>{
      for (final type in <InterfaceType>[?element.supertype, ...element.interfaces, ...element.mixins])
        if (unionAnnotationOf(type.element) != null) type.element,
    };
    if (unions.length > 1) {
      throw InvalidGenerationSourceError(
        '${element.name} is a case of ${unions.map((union) => union.name).join(' and ')}, '
        'and the JSON holds one tag: keep one @JsonUnion.',
        element: element,
      );
    }
    return unions.firstOrNull;
  }

  /// The tag of [element], a case of a `@JsonUnion` that renames the names
  /// of its cases with [rename]: its `@JsonTag`, or its name renamed.
  static String tagOf({required InterfaceElement element, required JsonRename rename}) {
    final annotation = _annotationOf(element: element, name: 'JsonTag');
    return annotation?.computeConstantValue()?.getField('tag')?.toStringValue() ??
        renamedKey(field: element.name!, rename: rename);
  }

  /// The union [element], annotated with `@JsonUnion` [annotation], whose
  /// cases are the classes of [library] that extend it.
  JsonUnionSpec readUnion({
    required InterfaceElement element,
    required DartObject annotation,
    required LibraryElement library,
  }) {
    final name = element.name!;
    if (element is! ClassElement || !element.isSealed) {
      throw InvalidGenerationSourceError(
        '@JsonUnion annotates a sealed class, and $name is not one: declare '
        'it sealed, so the builder knows every case.',
        element: element,
      );
    }
    if (jsonAnnotationOf(element) != null) {
      throw InvalidGenerationSourceError(
        '$name has both @Json and @JsonUnion: keep @JsonUnion, and put @Json '
        'on the classes that extend it.',
        element: element,
      );
    }
    if (element.typeParameters.isNotEmpty) {
      throw InvalidGenerationSourceError(
        '$name is generic, which @JsonUnion does not write yet: write its '
        'fromJson by hand.',
        element: element,
      );
    }
    final key = annotation.getField('key')!.toStringValue()!;
    final rename = JsonRename.values[annotation.getField('rename')!.getField('index')!.toIntValue()!];
    final cases = <JsonUnionCase>[];
    final tags = <String, String>{};
    for (final subtype in <InterfaceElement>[...library.classes, ...library.enums, ...library.mixins]) {
      if (subtype == element || unionOf(subtype) != element) continue;
      final subtypeName = subtype.name!;
      if (subtype is! ClassElement || jsonAnnotationOf(subtype) == null) {
        throw InvalidGenerationSourceError(
          '$subtypeName is a case of the union $name: annotate it with '
          '@Json(), so the union can read and write it.',
          element: subtype,
        );
      }
      final tag = tagOf(element: subtype, rename: rename);
      final twin = tags[tag];
      if (twin != null) {
        throw InvalidGenerationSourceError(
          '$twin and $subtypeName are both tagged "$tag" in the union $name, '
          'so the JSON cannot tell them apart: give one another @JsonTag.',
          element: subtype,
        );
      }
      tags[tag] = subtypeName;
      cases.add(JsonUnionCase(name: subtypeName, tag: tag));
    }
    if (cases.isEmpty) {
      throw InvalidGenerationSourceError(
        'The union $name has no case: declare the @Json() classes that '
        'extend it in its library.',
        element: element,
      );
    }
    final fallbackType = annotation.getField('fallback')?.toTypeValue();
    final fallback = fallbackType?.element;
    if (fallbackType != null && (fallback == null || unionOf(fallback as InterfaceElement) != element)) {
      throw InvalidGenerationSourceError(
        'The fallback ${fallbackType.getDisplayString()} of the union $name '
        'is not one of its cases: give a class that extends $name.',
        element: element,
      );
    }
    return JsonUnionSpec(name: name, prefix: prefix, key: key, cases: cases, fallback: fallback?.name);
  }

  /// The model [element], annotated with [annotation].
  JsonModelSpec read({required InterfaceElement element, required DartObject annotation}) {
    final name = element.name!;
    if (element is! ClassElement) {
      throw InvalidGenerationSourceError('@Json() annotates a class, and $name is not one.', element: element);
    }
    if (element.typeParameters.isNotEmpty) {
      throw InvalidGenerationSourceError(
        '$name is generic, which @Json() does not write yet: write a JsonType '
        'for it by hand.',
        element: element,
      );
    }
    final rename = JsonRename.values[annotation.getField('rename')!.getField('index')!.toIntValue()!];
    final isWritingFromJson = annotation.getField('isDecoding')!.toBoolValue()!;
    final isWritingToJson = annotation.getField('isEncoding')!.toBoolValue()!;
    final fields = _fieldsOf(element);
    final ignored = <String>{
      for (final field in fields)
        if (_has(field: field, annotation: 'JsonIgnore')) field.name!,
    };
    final arguments = isWritingFromJson
        ? _argumentsOf(element: element, fields: fields, ignored: ignored)
        : <String, _Argument>{};
    final specs = <JsonFieldSpec>[
      for (final field in fields)
        if (!ignored.contains(field.name))
          _fieldOf(field: field, rename: rename, argument: arguments[field.name], model: annotation),
    ];
    final owners = <String, String>{};
    for (final spec in specs) {
      final twin = owners[spec.key];
      if (twin != null) {
        throw InvalidGenerationSourceError(
          'The fields $twin and ${spec.name} of $name are both written at the '
          'key "${spec.key}": give one of them another @JsonName.',
          element: element,
        );
      }
      owners[spec.key] = spec.name;
    }
    final union = unionOf(element);
    if (union == null) {
      if (_annotationOf(element: element, name: 'JsonTag') != null) {
        throw InvalidGenerationSourceError(
          '@JsonTag tags a case of a @JsonUnion, and $name extends none: '
          'remove it, or annotate the sealed class $name extends with '
          '@JsonUnion.',
          element: element,
        );
      }
      return JsonModelSpec(
        name: name,
        prefix: prefix,
        isWritingFromJson: isWritingFromJson,
        isWritingToJson: isWritingToJson,
        isNullIncluded: annotation.getField('isNullIncluded')!.toBoolValue()!,
        fields: specs,
      );
    }
    return _caseOf(element: element, union: union, annotation: annotation, fields: specs);
  }

  /// The model [element], with its [fields], as a case of [union].
  JsonModelSpec _caseOf({
    required ClassElement element,
    required InterfaceElement union,
    required DartObject annotation,
    required List<JsonFieldSpec> fields,
  }) {
    final name = element.name!;
    final unionAnnotation = unionAnnotationOf(union)!.computeConstantValue()!;
    final key = unionAnnotation.getField('key')!.toStringValue()!;
    if (!annotation.getField('isDecoding')!.toBoolValue()! || !annotation.getField('isEncoding')!.toBoolValue()!) {
      throw InvalidGenerationSourceError(
        '$name is a case of the union ${union.name}, which reads and writes '
        'it: remove isDecoding: false and isEncoding: false.',
        element: element,
      );
    }
    final isFallback = unionAnnotation.getField('fallback')?.toTypeValue()?.element == element;
    final tagField = fields.where((field) => field.key == key).firstOrNull;
    if (tagField == null) {
      return JsonModelSpec(
        name: name,
        prefix: prefix,
        isWritingFromJson: true,
        isWritingToJson: true,
        isNullIncluded: annotation.getField('isNullIncluded')!.toBoolValue()!,
        fields: fields,
        tagKey: key,
        tag: tagOf(
          element: element,
          rename: JsonRename.values[unionAnnotation.getField('rename')!.getField('index')!.toIntValue()!],
        ),
      );
    }
    if (!isFallback || tagField.type.dartType != 'String') {
      throw InvalidGenerationSourceError(
        'The field ${tagField.name} of $name is written at "$key", the key of '
        'the tag of the union ${union.name}: give it another @JsonName, or '
        'the union another key. Only the fallback of the union may keep the '
        'tag it was read with, in a String field.',
        element: element,
      );
    }
    return JsonModelSpec(
      name: name,
      prefix: prefix,
      isWritingFromJson: true,
      isWritingToJson: true,
      isNullIncluded: annotation.getField('isNullIncluded')!.toBoolValue()!,
      fields: <JsonFieldSpec>[
        tagField,
        for (final field in fields)
          if (!identical(field, tagField)) field,
      ],
    );
  }

  /// The public instance fields of [element], in the order of their first
  /// declaration: those of its superclasses first, then those of its
  /// mixins. A field declared again keeps its place and takes the type of
  /// its last declaration.
  static List<FieldElement> _fieldsOf(ClassElement element) {
    final owners = <InterfaceElement>[];
    InterfaceElement? owner = element;
    while (owner != null && !(owner.library.isDartCore && owner.name == 'Object')) {
      owners.insertAll(0, <InterfaceElement>[for (final mixin in owner.mixins) mixin.element, owner]);
      owner = owner.supertype?.element;
    }
    final latest = <String, FieldElement>{};
    for (final owner in owners) {
      for (final field in owner.fields) {
        if (field.isStatic || !field.isOriginDeclaration || !field.isPublic) {
          continue;
        }
        latest[field.name!] = field;
      }
    }
    return latest.values.toList();
  }

  Map<String, _Argument> _argumentsOf({
    required ClassElement element,
    required List<FieldElement> fields,
    required Set<String> ignored,
  }) {
    final name = element.name!;
    if (element.isAbstract) {
      throw InvalidGenerationSourceError(
        '$name is abstract, so fromJson cannot create it: use '
        '@Json(isDecoding: false), or annotate the classes that extend it.',
        element: element,
      );
    }
    final constructor = element.unnamedConstructor;
    if (constructor == null || !constructor.isPublic) {
      throw InvalidGenerationSourceError(
        '$name has no public unnamed constructor, which fromJson calls: add '
        'one, such as const $name({required this.id}).',
        element: element,
      );
    }
    final known = <String>{for (final field in fields) field.name!};
    final arguments = <String, _Argument>{};
    var position = 0;
    var isSkipped = false;
    for (final parameter in constructor.formalParameters) {
      final parameterName = parameter.name!;
      if (!known.contains(parameterName)) {
        throw InvalidGenerationSourceError(
          'The parameter $parameterName of $name matches no public field, so '
          'fromJson cannot fill it: name it after a field.',
          element: parameter,
        );
      }
      if (ignored.contains(parameterName)) {
        if (parameter.isRequired && !parameter.hasDefaultValue) {
          throw InvalidGenerationSourceError(
            '$parameterName is @JsonIgnore, so fromJson cannot give it: make '
            'its parameter optional, with a default.',
            element: parameter,
          );
        }
        isSkipped = isSkipped || parameter.isPositional;
        continue;
      }
      if (parameter.isPositional && isSkipped) {
        throw InvalidGenerationSourceError(
          'The positional parameter $parameterName comes after an ignored '
          'one, which fromJson cannot leave out: make them named.',
          element: parameter,
        );
      }
      arguments[parameterName] = _Argument(
        kind: parameter.isNamed ? JsonArgument.named : JsonArgument.positional,
        position: parameter.isNamed ? null : position++,
        defaultCode: jsonDefaultCode(parameter: parameter, model: element),
      );
    }
    return arguments;
  }

  JsonFieldSpec _fieldOf({
    required FieldElement field,
    required JsonRename rename,
    required _Argument? argument,
    required DartObject model,
  }) {
    final name = field.name!;
    final converters = <JsonConverterAnnotation>[
      for (final annotation in field.metadata.annotations) ?JsonConverterAnnotation.of(annotation),
    ];
    final type = field.type;
    final kind = argument?.kind ?? _assignmentOf(field);
    try {
      final reader = JsonTypeReader(
        names: names,
        prefix: prefix,
        converters: converters,
        fallback: _fallbackOf(field),
        isDecoding: model.getField('isDecoding')!.toBoolValue()! && kind != JsonArgument.writtenOnly,
        isEncoding: model.getField('isEncoding')!.toBoolValue()!,
      );
      final code = reader.read(type);
      reader.checkConverters(type);
      return JsonFieldSpec(
        name: name,
        key: _keyOf(field) ?? renamedKey(field: name, rename: rename),
        type: code,
        argument: kind,
        defaultCode: argument?.defaultCode,
        isNullable: type is DynamicType || type.nullabilitySuffix == NullabilitySuffix.question,
        position: argument?.position,
      );
    } on JsonTypeRefusal catch (refusal) {
      throw InvalidGenerationSourceError(
        'The field $name cannot be written as JSON. ${refusal.message}',
        element: field,
      );
    }
  }

  /// The `@JsonFallback` of [field], or null.
  JsonFallbackAnnotation? _fallbackOf(FieldElement field) {
    final annotation = _annotationOf(element: field, name: 'JsonFallback');
    if (annotation == null) return null;
    final value = annotation.computeConstantValue()!.getField('value');
    final element = value?.type?.element;
    if (value == null || value.isNull || element is! EnumElement) {
      throw const JsonTypeRefusal(
        '@JsonFallback on a field gives the value unknown ones read as, such '
        'as @JsonFallback(Status.todo).',
      );
    }
    final index = value.getField('index')!.toIntValue()!;
    return JsonFallbackAnnotation(element: element, code: '${names.nameOf(element)}.${element.constants[index].name}');
  }

  static JsonArgument _assignmentOf(FieldElement field) {
    if (field.isFinal || field.setter == null) return JsonArgument.writtenOnly;
    return field.isLate && !field.hasInitializer ? JsonArgument.assigned : JsonArgument.assignedIfPresent;
  }

  static String? _keyOf(FieldElement field) {
    for (final annotation in field.metadata.annotations) {
      final value = annotation.computeConstantValue();
      if (isAnnotation(value: value, name: 'JsonName')) {
        return value!.getField('name')!.toStringValue();
      }
    }
    return null;
  }

  static bool _has({required FieldElement field, required String annotation}) =>
      field.metadata.annotations.any((each) => isAnnotation(value: each.computeConstantValue(), name: annotation));
}

/// How the constructor takes a field.
final class _Argument {
  final JsonArgument kind;
  final int? position;
  final String? defaultCode;

  const _Argument({required this.kind, required this.position, required this.defaultCode});
}
