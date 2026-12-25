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

import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/token.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/dart/element/element.dart';

/// The default value of [parameter], a parameter of the constructor of
/// [model], as code that compiles outside of [model]: in the part, where
/// `fromJson` is a top-level function.
///
/// A name of a static member of [model], which the default may use
/// unqualified inside the class, is written with the name of [model]
/// before it: `this.count = fallback` gives `Retry.fallback`.
String? jsonDefaultCode({required FormalParameterElement parameter, required InterfaceElement model}) {
  if (!parameter.hasDefaultValue) return null;
  final expression = parameter.constantInitializer;
  if (expression == null) return parameter.defaultValueCode;
  final statics = _StaticNames(model);
  expression.accept(statics);
  if (statics.offsets.isEmpty) return parameter.defaultValueCode;
  final code = StringBuffer();
  Token? previous;
  for (Token? token = expression.beginToken; token != null; token = token.next) {
    if (previous != null && token.offset > previous.end) code.write(' ');
    final qualified = '${model.name}.${token.lexeme}';
    if (!statics.offsets.contains(token.offset)) {
      code.write(token.lexeme);
    } else if (previous?.type == TokenType.STRING_INTERPOLATION_IDENTIFIER) {
      code.write('{$qualified}');
    } else {
      code.write(qualified);
    }
    if (token == expression.endToken) break;
    previous = token;
  }
  return code.toString();
}

/// Finds the names of the static members of a model used unqualified.
final class _StaticNames extends RecursiveAstVisitor<void> {
  final InterfaceElement model;

  /// The offsets of the names to qualify.
  final List<int> offsets = <int>[];

  _StaticNames(this.model);

  @override
  void visitSimpleIdentifier(SimpleIdentifier node) {
    if (_isStaticOfModel(node.element) && !_isQualified(node)) offsets.add(node.offset);
    super.visitSimpleIdentifier(node);
  }

  bool _isStaticOfModel(Element? element) {
    if (element == null || element.enclosingElement != model) return false;
    return switch (element) {
      ExecutableElement() => element.isStatic,
      FieldElement() => element.isStatic,
      _ => false,
    };
  }

  static bool _isQualified(SimpleIdentifier node) => switch (node.parent) {
    PrefixedIdentifier(:final identifier) => identical(identifier, node),
    PropertyAccess(:final propertyName) => identical(propertyName, node),
    MethodInvocation(:final methodName, :final target) => identical(methodName, node) && target != null,
    ConstructorName() || DotShorthandPropertyAccess() || DotShorthandInvocation() => true,
    DotShorthandConstructorInvocation() || Label() => true,
    _ => false,
  };
}
