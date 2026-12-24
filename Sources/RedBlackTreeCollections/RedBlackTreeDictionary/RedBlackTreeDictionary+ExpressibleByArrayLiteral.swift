//===----------------------------------------------------------------------===//
//
// This source file is part of the swift-ac-collections project.
//
// Copyright (c) 2024-2026 narumij.
// Licensed under the Apache License v2.0.
//
// SPDX-License-Identifier: Apache-2.0
//
// This implementation includes code derived from LLVM libc++'s red-black tree
// implementation, originally distributed under the Apache License v2.0 with
// LLVM Exceptions.
//
// Copyright © 2003-2026 The LLVM Project.
// Licensed under the Apache License v2.0 with LLVM Exceptions.
// The original license can be found at https://llvm.org/LICENSE.txt
//
// This Swift implementation includes modifications and adaptations made by
// narumij.
//
//===----------------------------------------------------------------------===//

// MARK: - ExpressibleByArrayLiteral

extension RedBlackTreeDictionary: ExpressibleByArrayLiteral {

  /// Creates a dictionary from a literal in the form `[("key", value), ...]`.
  ///
  /// To combine duplicate values during initialization, use
  /// ``init(_:uniquingKeysWith:)``.
  ///
  /// Example:
  /// ```swift
  /// let d: RedBlackTreeDictionary = [("a", 1), ("b", 2)]
  /// ```
  ///
  /// - Precondition: Every key in the literal is unique.
  /// - Parameter elements: The key-value pairs of the literal.
  /// - Complexity: O(*n* log *n*), where *n* is the number of literal pairs.
  @inlinable
  public init(arrayLiteral elements: (Key, Value)...) {
    var tree = _Tree.create(minimumCapacity: elements.count)
    tree.___insert_dictionary_literal(elements) {
      Base.__payload_($0)
    }
    self.init(__tree_: tree)
  }
}
