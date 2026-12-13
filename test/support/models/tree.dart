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

import 'package:fiber_json/fiber_json.dart';

part '../../gen/json/support/models/tree.g.dart';

/// A model that holds itself.
@Json()
final class Tree {
  final String name;
  final List<Tree> children;

  const Tree({required this.name, this.children = const []});

  factory Tree.fromJson(Object? json) => _$TreeFromJson(json);

  Map<String, Object?> toJson() => _$TreeToJson(this);
}

/// Two models that hold each other.
@Json()
final class Folder {
  final String name;
  final List<Document> documents;

  const Folder({required this.name, this.documents = const []});

  factory Folder.fromJson(Map<String, Object?> json) => _$FolderFromJson(json);

  Map<String, Object?> toJson() => _$FolderToJson(this);
}

@Json()
final class Document {
  final String title;
  final Folder? parent;

  const Document({required this.title, this.parent});

  factory Document.fromJson(Map<String, Object?> json) => _$DocumentFromJson(json);

  Map<String, Object?> toJson() => _$DocumentToJson(this);
}

/// A model that may point back to itself, which makes a cycle.
@Json()
final class Chain {
  final int id;
  Chain? next;

  Chain(this.id);

  factory Chain.fromJson(Map<String, Object?> json) => _$ChainFromJson(json);

  Map<String, Object?> toJson() => _$ChainToJson(this);
}
