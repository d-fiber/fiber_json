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

/// The code of a `JsonType` the builder writes for a type of Dart, such as
/// `JsonList<Tag>(JsonModel<Tag>(...))` for `List<Tag>`.
final class JsonTypeCode {
  /// The type of Dart, as written in the generated code: `List<Tag>`.
  final String dartType;

  /// The expression that creates the `JsonType`.
  final String code;

  /// Whether [code] is a constant, so the builder writes it `const`.
  final bool isConst;

  /// Whether its `encode` never throws, as for a `String` or an enum, so
  /// `toJson` calls it without naming the key of a fault.
  final bool isEncodingSafely;

  /// The `JsonType` of [dartType] that [code] creates.
  const JsonTypeCode({
    required this.dartType,
    required this.code,
    required this.isConst,
    this.isEncodingSafely = false,
  });
}
