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

// MARK: - CustomStringConvertible

extension RedBlackTreeBoundExpression: CustomStringConvertible {

  /// A string that spells the expression the way it is written in source.
  public var description: String {
    _internal.description
  }
}

// MARK: - CustomDebugStringConvertible

extension RedBlackTreeBoundExpression: CustomDebugStringConvertible {

  /// A string that spells the expression the way it is written in source, suitable for debugging.
  public var debugDescription: String {
    description
  }
}

extension RedBlackTreeBoundExpression.Internal {

  var description: String {
    var result = ""
    for i in 0..<count {
      result += self[i].description
    }
    return result
  }
}

extension RedBlackTreeBoundExpression.Op {

  var description: String {
    switch self {
    case .start:
      ".start"
    case .last:
      ".last"
    case .end:
      ".end"
    case .lowerBound(let key):
      ".lowerBound(\(String(reflecting: key)))"
    case .upperBound(let key):
      ".upperBound(\(String(reflecting: key)))"
    case .find(let key):
      ".find(\(String(reflecting: key)))"
    case .first(let key):
      ".first(\(String(reflecting: key)))"
    case .advanced(let offset, let limit):
      if let limit {
        ".advanced(by: \(offset), limit: \(limit.description))"
      } else {
        ".advanced(by: \(offset))"
      }
    case .before:
      ".before"
    case .after:
      ".after"
    #if DEBUG
      case .index:
        ".index(_)"
      case .debug(let error):
        ".debug(\(error))"
    #endif
    }
  }
}
